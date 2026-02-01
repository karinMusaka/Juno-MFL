#!/usr/bin/env python3
"""
Juno-MFL .amxd Generator (v3 — external poly~ voice patcher)
=============================================================
Generates a complete Max for Live Instrument patcher (Roland Juno-60 clone)
with correct polyphonic architecture:

  Main .amxd: midiin -> midiparse -> poly~ juno_voice (external .maxpat)
              gen~ juno_lfo -> poly~ signal inlet
              poly~ out -> gen~ juno_chorus -> plugout~
              UI controls -> s juno_params / direct gen~ messages

  juno_voice.maxpat (SEPARATE FILE — poly~ requires external patcher):
        in 1 (msg: note vel) -> unpack -> mtof -> sig~ -> gen~ (embedded)
        in~ 2 (signal: LFO) -> gen~ (embedded)
        r juno_params -> gen~ (embedded, Param messages)
        gen~ out -> out~ 1
        thispoly~ for voice management

gen~ LFO and Chorus are embedded inline in the main patcher.
gen~ voice code is embedded inside juno_voice.maxpat (gen~ supports embedded patchers).
"""

import json
import struct
import os
import sys
import re

# ---------------------------------------------------------------------------
# gen~ codebox source code (extracted from .gendsp XML files)
# ---------------------------------------------------------------------------

JUNO_VOICE_CODE = r"""// =====================================================
// Juno-MFL Voice DSP — gen~ codebox
// Roland Juno-60 Clone (Hera DSP algorithm reference)
// =====================================================

// --- Inputs ---
// in1 = gate (0/1)
// in2 = frequency (Hz)
// in3 = velocity (0-1)

// --- Parameters ---
// DCO
Param saw_level(0.2);          // Saw mix level
Param pulse_level(0.2);        // Pulse mix level
Param sub_level(0.195);        // Sub osc level
Param noise_level(0.0);        // Noise level
Param pwm_amount(0.5);         // PWM width (0-1)
Param pwm_lfo_amount(0.0);     // LFO modulation to PWM

// HPF
Param hpf_mode(0);             // 0=off, 1=225Hz, 2=339Hz, 3=720Hz

// VCF
Param vcf_cutoff(1.0);         // 0-1, mapped to Hz internally
Param vcf_resonance(0.0);      // 0-1
Param vcf_env_amount(0.0);     // -1 to 1
Param vcf_env_polarity(1);     // 1=positive, -1=negative
Param vcf_lfo_amount(0.0);     // 0-1
Param vcf_key_follow(0.0);     // 0-1

// VCA
Param vca_mode(0);             // 0=env, 1=gate
Param vca_level(0.8);          // 0-1

// ADSR
Param attack(0.01);            // seconds (0.001 - 3.0)
Param decay(0.3);              // seconds (0.002 - 12.0)
Param sustain(0.7);            // 0-1
Param release_time(0.3);       // seconds (0.002 - 12.0)

// LFO (received from global LFO via in4)
Param lfo_pitch_amount(0.0);   // LFO to DCO pitch

// --- State (History) ---
History h_phase(0);             // DCO saw phase
History h_sub_phase(0);         // Sub oscillator phase
History h_env_stage(0);         // 0=idle, 1=attack, 2=decay, 3=sustain, 4=release
History h_env_value(0);         // Current envelope value
History h_prev_gate(0);        // Previous gate for edge detection

// HPF state
History h_hpf_z1(0);           // HPF 1-pole state

// VCF state (4-pole TPT ladder)
History h_vcf_s1(0);
History h_vcf_s2(0);
History h_vcf_s3(0);
History h_vcf_s4(0);

// Pulse/Sub pole decay state (10ms time constant, Hera analog behavior)
History h_pulse_pole(0);
History h_sub_pole(0);

// Pink noise filter state (Paul Kellet approximation)
History h_pink_b0(0);
History h_pink_b1(0);
History h_pink_b2(0);

// Velocity hold (capture on note-on, hold through release)
History h_vel_hold(0);

// --- Read inputs ---
gate = in1;
freq = in2;
vel = in3;
lfo_in = in4;  // Global LFO signal (-1 to 1)

sr = samplerate;
dt = 1.0 / sr;

// =====================================================
// ADSR Envelope
// =====================================================

env_stage = h_env_stage;
env_value = h_env_value;
prev_gate = h_prev_gate;

// Gate edge detection
gate_on = (gate > 0.5) && (prev_gate <= 0.5);
gate_off = (gate <= 0.5) && (prev_gate > 0.5);
h_prev_gate = gate;

// State transitions
if (gate_on) {
    env_stage = 1;  // Attack
    h_vel_hold = vel;  // Capture velocity on note-on (hold through release)
}
if (gate_off && env_stage != 0) {
    env_stage = 4;  // Release
}

// Envelope computation (exponential curves)
if (env_stage == 1) {
    // Attack: exponential rise
    attack_coeff = exp(-1.0 / (max(attack, 0.001) * sr));
    env_value = 1.0 + attack_coeff * (env_value - 1.0);
    // Transition to decay when near target
    if (env_value > 0.999) {
        env_value = 1.0;
        env_stage = 2;
    }
} else if (env_stage == 2) {
    // Decay: exponential fall to sustain
    decay_coeff = exp(-1.0 / (max(decay, 0.002) * sr));
    env_value = sustain + decay_coeff * (env_value - sustain);
    if (abs(env_value - sustain) < 0.0001) {
        env_value = sustain;
        env_stage = 3;
    }
} else if (env_stage == 3) {
    // Sustain: hold
    env_value = sustain;
} else if (env_stage == 4) {
    // Release: exponential fall to zero
    release_coeff = exp(-1.0 / (max(release_time, 0.002) * sr));
    env_value = release_coeff * env_value;
    if (env_value < 0.0001) {
        env_value = 0.0;
        env_stage = 0;
    }
} else {
    // Idle
    env_value = 0.0;
}

h_env_stage = env_stage;
h_env_value = env_value;

// =====================================================
// DCO - Digitally Controlled Oscillator
// =====================================================

// LFO pitch modulation (semitones)
pitch_mod = lfo_in * lfo_pitch_amount * 12.0;  // Up to 1 octave
mod_freq = freq * pow(2.0, pitch_mod / 12.0);

// Phase increment
phase_inc = mod_freq / sr;

// PWM modulation
pw = clamp(pwm_amount + lfo_in * pwm_lfo_amount * 0.4, 0.05, 0.95);

// --- PolyBLEP function (inline) ---
// t = phase position (0-1), dt = phase increment
// PolyBLEP: polynomial bandlimited step

phase = h_phase;
phase += phase_inc;

// Wrap phase
if (phase >= 1.0) {
    phase -= 1.0;
}

// --- Saw wave with PolyBLEP ---
saw_naive = 2.0 * phase - 1.0;

// PolyBLEP correction at discontinuity (phase near 0/1)
saw_blep = 0.0;
t_saw = phase / phase_inc;
if (phase < phase_inc) {
    // Just after discontinuity
    saw_blep = t_saw + t_saw - t_saw * t_saw - 1.0;
} else if (phase > 1.0 - phase_inc) {
    // Just before discontinuity
    t_saw = (phase - 1.0) / phase_inc;
    saw_blep = t_saw * t_saw + t_saw + t_saw + 1.0;
}
saw_out = saw_naive - saw_blep;

// --- Pulse wave with PolyBLEP ---
pulse_naive = phase < pw ? 1.0 : -1.0;

// PolyBLEP at rising edge (phase = 0)
pulse_blep1 = 0.0;
if (phase < phase_inc) {
    t_p1 = phase / phase_inc;
    pulse_blep1 = t_p1 + t_p1 - t_p1 * t_p1 - 1.0;
} else if (phase > 1.0 - phase_inc) {
    t_p1 = (phase - 1.0) / phase_inc;
    pulse_blep1 = t_p1 * t_p1 + t_p1 + t_p1 + 1.0;
}

// PolyBLEP at falling edge (phase = pw)
pulse_blep2 = 0.0;
t_pw = phase - pw;
if (t_pw >= 0.0 && t_pw < phase_inc) {
    t_p2 = t_pw / phase_inc;
    pulse_blep2 = t_p2 + t_p2 - t_p2 * t_p2 - 1.0;
} else if (t_pw < 0.0 && t_pw > -phase_inc) {
    t_p2 = t_pw / phase_inc;
    pulse_blep2 = t_p2 * t_p2 + t_p2 + t_p2 + 1.0;
}
pulse_raw = pulse_naive + pulse_blep1 - pulse_blep2;

// Pole decay (10ms time constant) — analog capacitor behavior (Hera)
pole_coeff = exp(-1.0 / (0.01 * sr));
h_pulse_pole = pulse_raw + pole_coeff * (h_pulse_pole - pulse_raw);
pulse_out = h_pulse_pole;

// --- Sub oscillator (-1 octave square wave) ---
sub_phase = h_sub_phase;
sub_phase += phase_inc * 0.5;
if (sub_phase >= 1.0) {
    sub_phase -= 1.0;
}
sub_out = sub_phase < 0.5 ? 1.0 : -1.0;

// PolyBLEP on sub
sub_blep = 0.0;
sub_inc = phase_inc * 0.5;
if (sub_phase < sub_inc) {
    t_sub = sub_phase / sub_inc;
    sub_blep = t_sub + t_sub - t_sub * t_sub - 1.0;
} else if (sub_phase > 1.0 - sub_inc) {
    t_sub = (sub_phase - 1.0) / sub_inc;
    sub_blep = t_sub * t_sub + t_sub + t_sub + 1.0;
}
// Second edge at 0.5
t_sub2_pos = sub_phase - 0.5;
sub_blep2 = 0.0;
if (t_sub2_pos >= 0.0 && t_sub2_pos < sub_inc) {
    t_s2 = t_sub2_pos / sub_inc;
    sub_blep2 = t_s2 + t_s2 - t_s2 * t_s2 - 1.0;
} else if (t_sub2_pos < 0.0 && t_sub2_pos > -sub_inc) {
    t_s2 = t_sub2_pos / sub_inc;
    sub_blep2 = t_s2 * t_s2 + t_s2 + t_s2 + 1.0;
}
sub_raw = sub_out + sub_blep - sub_blep2;

// Pole decay on sub (same 10ms time constant as pulse)
h_sub_pole = sub_raw + pole_coeff * (h_sub_pole - sub_raw);
sub_out = h_sub_pole;

h_sub_phase = sub_phase;
h_phase = phase;

// --- Noise (Pink, Paul Kellet 3dB/octave filter) ---
white = noise();
h_pink_b0 = 0.99886 * h_pink_b0 + white * 0.0555179;
h_pink_b1 = 0.99332 * h_pink_b1 + white * 0.0750759;
h_pink_b2 = 0.96900 * h_pink_b2 + white * 0.1538520;
noise_out = (h_pink_b0 + h_pink_b1 + h_pink_b2 + white * 0.5362) * 0.2;

// --- DCO Mix ---
dco_out = saw_out * saw_level
        + pulse_out * pulse_level
        + sub_out * sub_level
        + noise_out * noise_level;

// Auto gain compensation (Hera formula)
lsum = saw_level + pulse_level + sub_level + noise_level;
gain_comp = 0.26 / (0.26 + (max(lsum, 0.26) - 0.26) * 0.3);
dco_out = dco_out * gain_comp;

// =====================================================
// HPF - High Pass Filter (1-pole)
// =====================================================

// Fixed cutoff frequencies for modes
hpf_freq = 0.0;
if (hpf_mode >= 0.5 && hpf_mode < 1.5) {
    hpf_freq = 225.0;
} else if (hpf_mode >= 1.5 && hpf_mode < 2.5) {
    hpf_freq = 339.0;
} else if (hpf_mode >= 2.5) {
    hpf_freq = 720.0;
}

hpf_out = dco_out;
if (hpf_freq > 0.0) {
    // 1-pole LPF coefficient
    hpf_g = tan(PI * hpf_freq / sr);
    hpf_G = hpf_g / (1.0 + hpf_g);

    // TPT 1-pole LPF
    hpf_v = (dco_out - h_hpf_z1) * hpf_G;
    hpf_lp = hpf_v + h_hpf_z1;
    h_hpf_z1 = hpf_lp + hpf_v;

    // HPF = input - LPF, with gain compensation (Hera)
    hpf_gain = min(hpf_mode * 1.33, 1.0);  // ~1.0/1.33/1.0 per mode
    hpf_out = (dco_out - hpf_lp) / max(1.0 - hpf_gain * 0.3, 0.5);
} else {
    h_hpf_z1 = 0.0;
}

// =====================================================
// VCF - Voltage Controlled Filter (4-pole TPT Ladder)
// IR3109 emulation with tanh nonlinearity
// =====================================================

// Cutoff frequency calculation
// vcf_cutoff: 0-1 mapped exponentially to 20Hz - 20kHz
base_cutoff = 20.0 * pow(1000.0, vcf_cutoff);

// Envelope modulation
env_mod = env_value * vcf_env_amount * vcf_env_polarity * 8000.0;

// LFO modulation
lfo_mod = lfo_in * vcf_lfo_amount * 4000.0;

// Key follow (relative to middle C = 261.6Hz)
key_mod = (mod_freq - 261.6) * vcf_key_follow;

// Final cutoff with clamp
fc = clamp(base_cutoff + env_mod + lfo_mod + key_mod, 20.0, min(20000.0, sr * 0.45));

// TPT coefficient (linear approximation matching Hera JpcVCF)
g = PI * fc / sr;
G = g / (1.0 + g);

// Resonance (k = 0 to 3.9, Hera value — prevents runaway self-oscillation)
k = vcf_resonance * 3.9;

// Retrieve state
s1 = h_vcf_s1;
s2 = h_vcf_s2;
s3 = h_vcf_s3;
s4 = h_vcf_s4;

// 4-pole TPT ladder with tanh nonlinearity
// Feedback path estimate (using previous state for zero-delay approximation)
feedback_est = s4;

// Input with resonance feedback
// tanh approximation: x * (27 + x*x) / (27 + 9*x*x)
u_raw = hpf_out - k * feedback_est;
u_x = u_raw * 0.5;
u = u_x * (27.0 + u_x * u_x) / (27.0 + 9.0 * u_x * u_x);  // tanh approx

// Stage 1 (linear cascade — tanh only on feedback, matching Hera JpcVCF)
v1 = (u - s1) * G;
lp1 = v1 + s1;
s1 = lp1 + v1;

// Stage 2
v2 = (lp1 - s2) * G;
lp2 = v2 + s2;
s2 = lp2 + v2;

// Stage 3
v3 = (lp2 - s3) * G;
lp3 = v3 + s3;
s3 = lp3 + v3;

// Stage 4
v4 = (lp3 - s4) * G;
lp4 = v4 + s4;
s4 = lp4 + v4;

// Store state
h_vcf_s1 = s1;
h_vcf_s2 = s2;
h_vcf_s3 = s3;
h_vcf_s4 = s4;

vcf_out = lp4;

// =====================================================
// VCA - Voltage Controlled Amplifier
// =====================================================

// VCA mode: envelope or gate
vca_env = vca_mode < 0.5 ? env_value : (gate > 0.5 ? 1.0 : 0.0);
vca_out = vcf_out * vca_env * vca_level * h_vel_hold;

// --- Output ---
out1 = vca_out;
"""

JUNO_LFO_CODE = r"""// =====================================================
// Juno-MFL Global LFO — gen~ codebox
// Triangle wave, 0.3-20Hz, with delay fade-in
// =====================================================

// --- Parameters ---
Param rate(1.0);            // LFO frequency in Hz (0.3 - 20)
Param delay_time(0.0);      // Delay before LFO starts (0 - 2 seconds)

// --- State ---
History h_phase(0);          // LFO phase accumulator
History h_delay_env(0);      // Delay fade-in envelope
History h_triggered(0);      // Whether any note is active

// --- Input ---
// in1 = gate signal (max of all voices, >0 = at least one note)
gate = in1;

sr = samplerate;
dt = 1.0 / sr;

// Clamp rate
lfo_rate = clamp(rate, 0.3, 20.0);

// Delay envelope (exponential fade-in when triggered)
triggered = h_triggered;
delay_env = h_delay_env;

if (gate > 0.5 && triggered < 0.5) {
    // Note on: reset delay envelope
    triggered = 1.0;
    delay_env = 0.0;
}
if (gate <= 0.5) {
    triggered = 0.0;
}

// Fade-in: exponential approach to 1.0
if (triggered > 0.5 && delay_time > 0.001) {
    delay_coeff = exp(-1.0 / (max(delay_time, 0.001) * sr));
    delay_env = 1.0 + delay_coeff * (delay_env - 1.0);
} else if (triggered > 0.5) {
    delay_env = 1.0;
}

h_triggered = triggered;
h_delay_env = delay_env;

// Triangle wave LFO
phase = h_phase;
phase += lfo_rate * dt;
if (phase >= 1.0) {
    phase -= 1.0;
}
h_phase = phase;

// Triangle: ramp up 0-0.5, ramp down 0.5-1.0, output -1 to 1
tri = phase < 0.5 ? (4.0 * phase - 1.0) : (3.0 - 4.0 * phase);

// Apply delay envelope
lfo_out = tri * delay_env;

// --- Output ---
out1 = lfo_out;
"""

JUNO_CHORUS_CODE = r"""// =====================================================
// Juno-MFL BBD Chorus — gen~ codebox
// 3-mode stereo chorus (Hera parameter reference)
// =====================================================
// Mode I:   0.513 Hz tri LFO, delay 1.54-5.15ms(L) / 1.51-5.40ms(R), R inverted
// Mode II:  0.863 Hz tri LFO, same delay ranges, R inverted
// Mode I+II: 9.75 Hz sine LFO, delay 3.22-3.56ms(L) / 3.28-3.65ms(R), mono

// --- Parameters ---
Param chorus_1(0);          // Mode I toggle (0/1)
Param chorus_2(0);          // Mode II toggle (0/1)

// --- State ---
History h_lfo_phase(0);     // Chorus LFO phase
History h_aa_z1(0);         // AA filter stage 1 state
History h_aa_z2(0);         // AA filter stage 2 state
History h_aa_z3(0);         // AA filter stage 3 state
History h_aa_z4(0);         // AA filter stage 4 state

// --- Delay lines ---
// Max delay = 6ms at 96kHz = 576 samples; use 1024 for safety
Delay del_L(1024);
Delay del_R(1024);

// --- Input ---
// in1 = mono input signal
input = in1;

sr = samplerate;
dt = 1.0 / sr;

// Determine active mode
mode1 = chorus_1 > 0.5;
mode2 = chorus_2 > 0.5;
both = mode1 && mode2;
active = mode1 || mode2;

// --- BBD Anti-aliasing: 10kHz 4-pole LPF on input (Hera uses 4-pole) ---
aa_g = tan(PI * 10000.0 / sr);
aa_G = aa_g / (1.0 + aa_g);

// Stage 1
aa_v1 = (input - h_aa_z1) * aa_G;
aa_lp1 = aa_v1 + h_aa_z1;
h_aa_z1 = aa_lp1 + aa_v1;

// Stage 2
aa_v2 = (aa_lp1 - h_aa_z2) * aa_G;
aa_lp2 = aa_v2 + h_aa_z2;
h_aa_z2 = aa_lp2 + aa_v2;

// Stage 3
aa_v3 = (aa_lp2 - h_aa_z3) * aa_G;
aa_lp3 = aa_v3 + h_aa_z3;
h_aa_z3 = aa_lp3 + aa_v3;

// Stage 4
aa_v4 = (aa_lp3 - h_aa_z4) * aa_G;
aa_lp4 = aa_v4 + h_aa_z4;
h_aa_z4 = aa_lp4 + aa_v4;

filtered_input = aa_lp4;

// --- LFO ---
lfo_phase = h_lfo_phase;

// Select LFO rate based on mode
lfo_rate = 0.0;
if (both) {
    lfo_rate = 9.75;
} else if (mode2) {
    lfo_rate = 0.863;
} else if (mode1) {
    lfo_rate = 0.513;
}

lfo_phase += lfo_rate * dt;
if (lfo_phase >= 1.0) {
    lfo_phase -= 1.0;
}
h_lfo_phase = lfo_phase;

// LFO waveform: triangle for Mode I/II, sine for Mode I+II
lfo_val = 0.0;
if (both) {
    lfo_val = sin(TWOPI * lfo_phase);
} else {
    lfo_val = lfo_phase < 0.5 ? (4.0 * lfo_phase - 1.0) : (3.0 - 4.0 * lfo_phase);
}

// --- Delay time calculation ---
// lfo_val ranges -1 to 1, map to delay range
// Convert ms to samples

delay_L_ms = 0.0;
delay_R_ms = 0.0;

if (both) {
    // Mode I+II: narrow modulation
    delay_L_center = (3.22 + 3.56) * 0.5;  // 3.39ms
    delay_L_depth = (3.56 - 3.22) * 0.5;   // 0.17ms
    delay_R_center = (3.28 + 3.65) * 0.5;  // 3.465ms
    delay_R_depth = (3.65 - 3.28) * 0.5;   // 0.185ms

    delay_L_ms = delay_L_center + lfo_val * delay_L_depth;
    delay_R_ms = delay_R_center + lfo_val * delay_R_depth;
} else {
    // Mode I or II: wide modulation
    delay_L_center = (1.54 + 5.15) * 0.5;  // 3.345ms
    delay_L_depth = (5.15 - 1.54) * 0.5;   // 1.805ms
    delay_R_center = (1.51 + 5.40) * 0.5;  // 3.455ms
    delay_R_depth = (5.40 - 1.51) * 0.5;   // 1.945ms

    delay_L_ms = delay_L_center + lfo_val * delay_L_depth;
    delay_R_ms = delay_R_center + lfo_val * delay_R_depth;
}

delay_L_samps = delay_L_ms * sr * 0.001;
delay_R_samps = delay_R_ms * sr * 0.001;

// --- Write to delay lines ---
del_L.write(filtered_input);
del_R.write(filtered_input);

// --- Read from delay lines (Hermite cubic interpolation) ---
// gen~ codebox Delay.read() uses linear interp by default.
// Manual 4-point Hermite for BBD quality.

// Left channel
d_L_int = floor(delay_L_samps);
d_L_frac = delay_L_samps - d_L_int;
xm1_L = del_L.read(d_L_int - 1);
x0_L = del_L.read(d_L_int);
x1_L = del_L.read(d_L_int + 1);
x2_L = del_L.read(d_L_int + 2);
c_L = (x1_L - xm1_L) * 0.5;
v_L = x0_L - x1_L;
w_L = c_L + v_L;
a_L = w_L + v_L + (x2_L - x0_L) * 0.5;
wet_L = ((a_L * d_L_frac - w_L - a_L) * d_L_frac + c_L) * d_L_frac + x0_L;

// Right channel
d_R_int = floor(delay_R_samps);
d_R_frac = delay_R_samps - d_R_int;
xm1_R = del_R.read(d_R_int - 1);
x0_R = del_R.read(d_R_int);
x1_R = del_R.read(d_R_int + 1);
x2_R = del_R.read(d_R_int + 2);
c_R = (x1_R - xm1_R) * 0.5;
v_R = x0_R - x1_R;
w_R = c_R + v_R;
a_R = w_R + v_R + (x2_R - x0_R) * 0.5;
wet_R = ((a_R * d_R_frac - w_R - a_R) * d_R_frac + c_R) * d_R_frac + x0_R;

// --- Stereo processing ---
// Mode I/II: R phase inverted
// Mode I+II: mono (no inversion)
if (!both) {
    wet_R = -wet_R;
}

// --- Mix ---
dry_gain = 0.83;

if (active) {
    // Wet/Dry 1:1 mix
    out1 = input * dry_gain + wet_L;
    out2 = input * dry_gain + wet_R;
} else {
    // Bypass: mono to both channels
    out1 = input;
    out2 = input;
}
"""

# ---------------------------------------------------------------------------
# ID counter
# ---------------------------------------------------------------------------
_id_counter = 0

def next_id():
    global _id_counter
    _id_counter += 1
    return f"obj-{_id_counter}"

def reset_ids():
    global _id_counter
    _id_counter = 0

# ---------------------------------------------------------------------------
# Object builders
# ---------------------------------------------------------------------------

def box(obj_id, maxclass, text=None, numinlets=1, numoutlets=1,
        outlettype=None, patching_rect=None, presentation=0,
        presentation_rect=None, extra=None):
    """Build a box dict."""
    b = {
        "id": obj_id,
        "maxclass": maxclass,
        "numinlets": numinlets,
        "numoutlets": numoutlets,
    }
    if outlettype is not None:
        b["outlettype"] = outlettype
    else:
        b["outlettype"] = [""] * numoutlets
    if text is not None:
        b["text"] = text
    if patching_rect:
        b["patching_rect"] = patching_rect
    else:
        b["patching_rect"] = [0, 0, 50, 22]
    if presentation:
        b["presentation"] = 1
        if presentation_rect:
            b["presentation_rect"] = presentation_rect
    if extra:
        b.update(extra)
    return {"box": b}


def live_dial(obj_id, shortname, longname, minimum=0.0, maximum=1.0,
              initial=0.0, unitstyle=1, exponent=1.0,
              patching_rect=None, presentation_rect=None, steps=0,
              varname=None):
    """Build a live.dial box."""
    vn = varname or longname
    b = {
        "id": obj_id,
        "maxclass": "live.dial",
        "varname": vn,
        "numinlets": 1,
        "numoutlets": 2,
        "outlettype": ["", "float"],
        "patching_rect": patching_rect or [0, 0, 44, 66],
        "presentation": 1,
        "presentation_rect": presentation_rect or [0, 0, 44, 66],
        "parameter_enable": 1,
        "saved_attribute_attributes": {
            "valueof": {
                "parameter_longname": longname,
                "parameter_shortname": shortname,
                "parameter_type": 0,
                "parameter_mmin": minimum,
                "parameter_mmax": maximum,
                "parameter_initial_enable": 1,
                "parameter_initial": [initial],
                "parameter_unitstyle": unitstyle,
            }
        }
    }
    if exponent != 1.0:
        b["saved_attribute_attributes"]["valueof"]["parameter_exponent"] = exponent
    if steps > 0:
        b["saved_attribute_attributes"]["valueof"]["parameter_steps"] = steps
    return {"box": b}


def live_toggle(obj_id, shortname, longname, initial=0,
                patching_rect=None, presentation_rect=None, varname=None):
    """Build a live.toggle box."""
    vn = varname or longname
    b = {
        "id": obj_id,
        "maxclass": "live.toggle",
        "varname": vn,
        "numinlets": 1,
        "numoutlets": 1,
        "outlettype": [""],
        "patching_rect": patching_rect or [0, 0, 24, 24],
        "presentation": 1,
        "presentation_rect": presentation_rect or [0, 0, 24, 24],
        "parameter_enable": 1,
        "saved_attribute_attributes": {
            "valueof": {
                "parameter_longname": longname,
                "parameter_shortname": shortname,
                "parameter_type": 2,
                "parameter_mmax": 1.0,
                "parameter_initial_enable": 1,
                "parameter_initial": [initial],
                "parameter_enum": ["off", "on"],
            }
        }
    }
    return {"box": b}


def live_menu(obj_id, shortname, longname, items, initial=0,
              patching_rect=None, presentation_rect=None, varname=None):
    """Build a live.menu box."""
    vn = varname or longname
    b = {
        "id": obj_id,
        "maxclass": "live.menu",
        "varname": vn,
        "numinlets": 1,
        "numoutlets": 3,
        "outlettype": ["", "", "float"],
        "patching_rect": patching_rect or [0, 0, 60, 20],
        "presentation": 1,
        "presentation_rect": presentation_rect or [0, 0, 60, 20],
        "parameter_enable": 1,
        "saved_attribute_attributes": {
            "valueof": {
                "parameter_longname": longname,
                "parameter_shortname": shortname,
                "parameter_type": 2,
                "parameter_mmax": float(len(items) - 1),
                "parameter_initial_enable": 1,
                "parameter_initial": [initial],
                "parameter_enum": items,
            }
        }
    }
    return {"box": b}


def conn(src_id, src_outlet, dst_id, dst_inlet):
    """Build a patchline connection."""
    return {
        "patchline": {
            "source": [src_id, src_outlet],
            "destination": [dst_id, dst_inlet],
        }
    }


# ---------------------------------------------------------------------------
# Embedded gen~ patcher builder
# ---------------------------------------------------------------------------

def build_gen_patcher(code, num_inputs, num_outputs, input_comments=None):
    """Build a gen~ embedded patcher with codebox, in/out objects, and lines.

    Args:
        code: genexpr codebox source code string
        num_inputs: number of signal inputs (in 1, in 2, ...)
        num_outputs: number of signal outputs (out 1, out 2, ...)
        input_comments: optional list of comment strings for each input
    Returns:
        dict: the patcher structure for embedding in gen~ box
    """
    gen_boxes = []
    gen_lines = []

    # Codebox
    codebox_id = "obj-code"
    gen_boxes.append({
        "box": {
            "maxclass": "codebox",
            "id": codebox_id,
            "numinlets": num_inputs,
            "numoutlets": num_outputs,
            "outlettype": [""] * num_outputs,
            "patching_rect": [50, 100, 500, 300],
            "code": code.strip()
        }
    })

    # Input objects
    input_ids = []
    for i in range(num_inputs):
        in_id = f"obj-in{i+1}"
        comment = ""
        if input_comments and i < len(input_comments):
            comment = f" @comment {input_comments[i]}"
        gen_boxes.append({
            "box": {
                "maxclass": "newobj",
                "text": f"in {i+1}{comment}",
                "id": in_id,
                "numinlets": 0,
                "numoutlets": 1,
                "outlettype": [""],
                "patching_rect": [50 + i * 120, 30, 100, 22]
            }
        })
        input_ids.append(in_id)
        # Connect in N -> codebox inlet N-1
        gen_lines.append({
            "patchline": {
                "source": [in_id, 0],
                "destination": [codebox_id, i]
            }
        })

    # Output objects
    for i in range(num_outputs):
        out_id = f"obj-out{i+1}"
        gen_boxes.append({
            "box": {
                "maxclass": "newobj",
                "text": f"out {i+1}",
                "id": out_id,
                "numinlets": 1,
                "numoutlets": 0,
                "outlettype": [],
                "patching_rect": [50 + i * 120, 450, 50, 22]
            }
        })
        # Connect codebox outlet N -> out N+1
        gen_lines.append({
            "patchline": {
                "source": [codebox_id, i],
                "destination": [out_id, 0]
            }
        })

    return {
        "fileversion": 1,
        "appversion": {
            "major": 9, "minor": 0, "revision": 9,
            "architecture": "x64", "modernui": 1
        },
        "classnamespace": "dsp.gen",
        "rect": [0, 0, 600, 500],
        "bglocked": 0,
        "openinpresentation": 0,
        "default_fontsize": 12.0,
        "gridsize": [15.0, 15.0],
        "boxes": gen_boxes,
        "lines": gen_lines,
    }


# ---------------------------------------------------------------------------
# Voice patcher (juno_voice.maxpat — standalone external file for poly~)
# ---------------------------------------------------------------------------

def build_voice_patcher():
    """Build juno_voice.maxpat as a standalone .maxpat file.

    poly~ CANNOT use embedded subpatchers — it requires an external .maxpat
    file on disk. gen~ inside the voice patcher CAN embed its code via the
    patcher field with classnamespace "dsp.gen".
    """
    # Use a separate ID namespace so we don't collide with main patcher IDs
    boxes = []
    lines = []
    _vid = [0]

    def vid():
        _vid[0] += 1
        return f"vobj-{_vid[0]}"

    def vbox(obj_id, maxclass, text=None, numinlets=1, numoutlets=1,
             outlettype=None, patching_rect=None, extra=None):
        b = {
            "id": obj_id,
            "maxclass": maxclass,
            "numinlets": numinlets,
            "numoutlets": numoutlets,
        }
        if outlettype is not None:
            b["outlettype"] = outlettype
        else:
            b["outlettype"] = [""] * numoutlets
        if text is not None:
            b["text"] = text
        b["patching_rect"] = patching_rect or [0, 0, 50, 22]
        if extra:
            b.update(extra)
        return {"box": b}

    def vconn(src_id, src_outlet, dst_id, dst_inlet):
        return {
            "patchline": {
                "source": [src_id, src_outlet],
                "destination": [dst_id, dst_inlet],
            }
        }

    # --- in 1: message inlet (note vel list from midiparse) ---
    id_in1 = vid()
    boxes.append(vbox(id_in1, "newobj", text="in 1",
                      numinlets=0, numoutlets=1,
                      outlettype=[""],
                      patching_rect=[100, 30, 30, 22],
                      extra={"comment": "note vel list"}))

    # --- in~ 2: signal inlet (LFO) ---
    id_in2 = vid()
    boxes.append(vbox(id_in2, "newobj", text="in~ 2",
                      numinlets=0, numoutlets=1,
                      outlettype=["signal"],
                      patching_rect=[400, 30, 40, 22],
                      extra={"comment": "LFO signal"}))

    # --- unpack i i ---
    id_unpack = vid()
    boxes.append(vbox(id_unpack, "newobj", text="unpack i i",
                      numinlets=1, numoutlets=2,
                      outlettype=["int", "int"],
                      patching_rect=[100, 80, 80, 22]))
    lines.append(vconn(id_in1, 0, id_unpack, 0))

    # --- mtof ---
    id_mtof = vid()
    boxes.append(vbox(id_mtof, "newobj", text="mtof",
                      numinlets=1, numoutlets=1,
                      outlettype=[""],
                      patching_rect=[50, 120, 40, 22]))
    lines.append(vconn(id_unpack, 0, id_mtof, 0))

    # --- sig~ for freq ---
    id_sig_freq = vid()
    boxes.append(vbox(id_sig_freq, "newobj", text="sig~",
                      numinlets=1, numoutlets=1,
                      outlettype=["signal"],
                      patching_rect=[50, 160, 40, 22]))
    lines.append(vconn(id_mtof, 0, id_sig_freq, 0))

    # --- / 127. for velocity ---
    id_div = vid()
    boxes.append(vbox(id_div, "newobj", text="/ 127.",
                      numinlets=2, numoutlets=1,
                      outlettype=["float"],
                      patching_rect=[170, 120, 50, 22]))
    lines.append(vconn(id_unpack, 1, id_div, 0))

    # --- sig~ for vel ---
    id_sig_vel = vid()
    boxes.append(vbox(id_sig_vel, "newobj", text="sig~",
                      numinlets=1, numoutlets=1,
                      outlettype=["signal"],
                      patching_rect=[170, 160, 40, 22]))
    lines.append(vconn(id_div, 0, id_sig_vel, 0))

    # --- > 0 for gate ---
    id_gt = vid()
    boxes.append(vbox(id_gt, "newobj", text="> 0",
                      numinlets=2, numoutlets=1,
                      outlettype=["int"],
                      patching_rect=[270, 120, 40, 22]))
    lines.append(vconn(id_unpack, 1, id_gt, 0))

    # --- sig~ for gate ---
    id_sig_gate = vid()
    boxes.append(vbox(id_sig_gate, "newobj", text="sig~",
                      numinlets=1, numoutlets=1,
                      outlettype=["signal"],
                      patching_rect=[270, 160, 40, 22]))
    lines.append(vconn(id_gt, 0, id_sig_gate, 0))

    # --- r juno_params ---
    id_recv = vid()
    boxes.append(vbox(id_recv, "newobj", text="r juno_params",
                      numinlets=0, numoutlets=1,
                      outlettype=[""],
                      patching_rect=[400, 150, 90, 22]))

    # --- gen~ juno_voice (EMBEDDED — gen~ supports embedded patchers) ---
    id_gen_voice = vid()
    voice_patcher = build_gen_patcher(
        JUNO_VOICE_CODE,
        num_inputs=4,
        num_outputs=1,
        input_comments=["gate", "freq", "vel", "lfo"]
    )
    gen_voice_box = {
        "id": id_gen_voice,
        "maxclass": "newobj",
        "text": "gen~",
        "numinlets": 4,
        "numoutlets": 1,
        "outlettype": ["signal"],
        "patching_rect": [100, 250, 200, 22],
        "patcher": voice_patcher,
        "saved_object_attributes": {
            "description": "",
            "globalpatchername": "",
            "tags": ""
        }
    }
    boxes.append({"box": gen_voice_box})

    # Connections to gen~:
    # inlet 0 = gate (signal), inlet 1 = freq (signal),
    # inlet 2 = vel (signal), inlet 3 = lfo (signal)
    # inlet 0 also receives messages from r juno_params
    lines.append(vconn(id_sig_gate, 0, id_gen_voice, 0))   # gate -> in1
    lines.append(vconn(id_sig_freq, 0, id_gen_voice, 1))   # freq -> in2
    lines.append(vconn(id_sig_vel, 0, id_gen_voice, 2))    # vel  -> in3
    lines.append(vconn(id_in2, 0, id_gen_voice, 3))        # lfo  -> in4
    lines.append(vconn(id_recv, 0, id_gen_voice, 0))       # params -> first inlet (messages)

    # --- out~ 1 ---
    id_out1 = vid()
    boxes.append(vbox(id_out1, "newobj", text="out~ 1",
                      numinlets=1, numoutlets=0,
                      outlettype=[],
                      patching_rect=[100, 320, 42, 22],
                      extra={"comment": "voice output"}))
    lines.append(vconn(id_gen_voice, 0, id_out1, 0))

    # --- thispoly~ ---
    # thispoly~ busy state: nonzero = busy (don't allocate), 0 = available
    # Send gate (vel > 0) directly: note-on → 1 (busy), note-off → 0 (available)
    id_thispoly = vid()
    boxes.append(vbox(id_thispoly, "newobj", text="thispoly~",
                      numinlets=1, numoutlets=2,
                      outlettype=["int", "int"],
                      patching_rect=[400, 250, 70, 22]))
    lines.append(vconn(id_gt, 0, id_thispoly, 0))

    # Return as a standard .maxpat JSON structure (NO binary header)
    return {
        "patcher": {
            "fileversion": 1,
            "appversion": {
                "major": 9, "minor": 0, "revision": 9,
                "architecture": "x64", "modernui": 1
            },
            "classnamespace": "box",
            "rect": [0, 0, 600, 400],
            "gridsize": [15.0, 15.0],
            "boxes": boxes,
            "lines": lines,
        }
    }


def write_voice_patcher(voice_dict, output_path):
    """Write juno_voice.maxpat as plain JSON (no binary header)."""
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    with open(output_path, "w") as f:
        json.dump(voice_dict, f, indent=2, ensure_ascii=False)
    size = os.path.getsize(output_path)
    return size


# ---------------------------------------------------------------------------
# Main patcher
# ---------------------------------------------------------------------------

def build_main_patcher():
    reset_ids()

    boxes = []
    lines = []

    # ====== MIDI chain ======
    # midiin
    id_midiin = next_id()
    boxes.append(box(id_midiin, "newobj", text="midiin",
                     numinlets=1, numoutlets=1,
                     outlettype=["int"],
                     patching_rect=[50, 30, 50, 22]))

    # midiparse
    id_midiparse = next_id()
    boxes.append(box(id_midiparse, "newobj", text="midiparse",
                     numinlets=1, numoutlets=8,
                     outlettype=["", "", "", "", "", "", "", ""],
                     patching_rect=[50, 65, 80, 22]))
    lines.append(conn(id_midiin, 0, id_midiparse, 0))

    # ====== LFO gen~ (EMBEDDED) ======
    id_gen_lfo = next_id()
    lfo_patcher = build_gen_patcher(
        JUNO_LFO_CODE,
        num_inputs=1,
        num_outputs=1,
        input_comments=["gate"]
    )
    lfo_gen_box = {
        "id": id_gen_lfo,
        "maxclass": "newobj",
        "text": "gen~",
        "numinlets": 1,
        "numoutlets": 1,
        "outlettype": ["signal"],
        "patching_rect": [300, 100, 130, 22],
        "patcher": lfo_patcher,
        "saved_object_attributes": {
            "description": "",
            "globalpatchername": "",
            "tags": ""
        }
    }
    boxes.append({"box": lfo_gen_box})

    # ====== prepend midinote (for poly~ voice allocation) ======
    # poly~ needs "midinote pitch vel" messages for proper voice allocation.
    # Without this, raw note/vel lists go round-robin and note-off hits wrong voice.
    id_prepend_midinote = next_id()
    boxes.append(box(id_prepend_midinote, "newobj", text="prepend midinote",
                     numinlets=1, numoutlets=1,
                     outlettype=[""],
                     patching_rect=[50, 100, 110, 22]))
    lines.append(conn(id_midiparse, 0, id_prepend_midinote, 0))

    # ====== poly~ (6 voices, loads external juno_voice.maxpat) ======
    # poly~ CANNOT use embedded subpatchers — it requires an external .maxpat file.
    # No "patcher" field, no "saved_object_attributes" needed.
    id_poly = next_id()
    poly_box = {
        "id": id_poly,
        "maxclass": "newobj",
        "text": "poly~ juno_voice 6 @steal 1",
        "numinlets": 2,
        "numoutlets": 2,
        "outlettype": ["signal", ""],
        "patching_rect": [50, 150, 250, 22],
    }
    boxes.append({"box": poly_box})

    # prepend midinote -> poly~ inlet 0 (voice allocation)
    lines.append(conn(id_prepend_midinote, 0, id_poly, 0))
    # LFO signal -> poly~ inlet 1
    lines.append(conn(id_gen_lfo, 0, id_poly, 1))

    # ====== Chorus gen~ (EMBEDDED) ======
    id_gen_chorus = next_id()
    chorus_patcher = build_gen_patcher(
        JUNO_CHORUS_CODE,
        num_inputs=1,
        num_outputs=2,
        input_comments=["mono_in"]
    )
    chorus_gen_box = {
        "id": id_gen_chorus,
        "maxclass": "newobj",
        "text": "gen~",
        "numinlets": 1,
        "numoutlets": 2,
        "outlettype": ["signal", "signal"],
        "patching_rect": [50, 210, 150, 22],
        "patcher": chorus_patcher,
        "saved_object_attributes": {
            "description": "",
            "globalpatchername": "",
            "tags": ""
        }
    }
    boxes.append({"box": chorus_gen_box})
    lines.append(conn(id_poly, 0, id_gen_chorus, 0))

    # ====== plugout~ (stereo) ======
    id_plugout = next_id()
    boxes.append(box(id_plugout, "newobj", text="plugout~ 1 2",
                     numinlets=2, numoutlets=0,
                     outlettype=[],
                     patching_rect=[50, 270, 80, 22]))
    lines.append(conn(id_gen_chorus, 0, id_plugout, 0))
    lines.append(conn(id_gen_chorus, 1, id_plugout, 1))

    # ====== send object for juno_params ======
    id_send = next_id()
    boxes.append(box(id_send, "newobj", text="s juno_params",
                     numinlets=1, numoutlets=0,
                     outlettype=[],
                     patching_rect=[600, 450, 85, 22]))

    # ====== autopattr for parameter persistence ======
    id_autopattr = next_id()
    boxes.append(box(id_autopattr, "newobj", text="autopattr @autoname 1",
                     numinlets=1, numoutlets=1,
                     outlettype=[""],
                     patching_rect=[650, 30, 120, 22]))

    # live.banks removed — Push mapping will be added later via Max GUI
    # (programmatic live.banks format causes "extra arguments" errors)

    # ====================================================================
    # UI CONTROLS - Row 1 (y=10)
    # ====================================================================
    y1 = 10
    ctrl_y = 340  # patching y for controls

    # Helper: track prepend objects that connect to s juno_params
    prepends_to_send = []
    # Helper: track prepend objects that connect to gen~ juno_lfo
    prepends_to_lfo = []
    # Helper: track prepend objects that connect to gen~ juno_chorus
    prepends_to_chorus = []

    def add_dial_to_params(shortname, longname, x_pres, y_pres,
                           minimum, maximum, initial, unitstyle=1,
                           exponent=1.0, param_name=None, steps=0,
                           x_patch=None):
        """Add a live.dial -> prepend -> s juno_params chain."""
        nonlocal ctrl_y
        xp = x_patch if x_patch else x_pres + 400
        id_dial = next_id()
        boxes.append(live_dial(id_dial, shortname, longname,
                               minimum=minimum, maximum=maximum,
                               initial=initial, unitstyle=unitstyle,
                               exponent=exponent, steps=steps,
                               patching_rect=[xp, ctrl_y, 44, 66],
                               presentation_rect=[x_pres, y_pres, 44, 66]))
        id_prepend = next_id()
        pname = param_name or longname
        boxes.append(box(id_prepend, "newobj",
                         text=f"prepend {pname}",
                         numinlets=1, numoutlets=1,
                         outlettype=[""],
                         patching_rect=[xp, ctrl_y + 75, 100, 22]))
        # live.dial outlet 0 = value outlet
        lines.append(conn(id_dial, 0, id_prepend, 0))
        prepends_to_send.append(id_prepend)
        return id_dial

    def add_toggle_to_params(shortname, longname, x_pres, y_pres,
                             initial, param_name, scale_value=None,
                             scale_mode=None, x_patch=None):
        """Add a live.toggle -> multiply/expr -> prepend -> s juno_params chain.

        scale_mode:
            "multiply" - use * scale_value (toggle 0/1 * level)
            "bipolar"  - use expr $i1 * 2 - 1 (maps 0->-1, 1->1)
        """
        nonlocal ctrl_y
        xp = x_patch if x_patch else x_pres + 400
        id_toggle = next_id()
        boxes.append(live_toggle(id_toggle, shortname, longname,
                                 initial=initial,
                                 patching_rect=[xp, ctrl_y, 24, 24],
                                 presentation_rect=[x_pres, y_pres + 20, 24, 24]))

        prev_id = id_toggle
        prev_out = 0

        if scale_mode == "multiply" and scale_value is not None:
            id_mul = next_id()
            boxes.append(box(id_mul, "newobj",
                             text=f"* {scale_value}",
                             numinlets=2, numoutlets=1,
                             outlettype=["float"],
                             patching_rect=[xp, ctrl_y + 35, 80, 22]))
            lines.append(conn(id_toggle, 0, id_mul, 0))
            prev_id = id_mul
            prev_out = 0
        elif scale_mode == "bipolar":
            id_expr = next_id()
            boxes.append(box(id_expr, "newobj",
                             text="expr $i1 * 2 - 1",
                             numinlets=1, numoutlets=1,
                             outlettype=[""],
                             patching_rect=[xp, ctrl_y + 35, 120, 22]))
            lines.append(conn(id_toggle, 0, id_expr, 0))
            prev_id = id_expr
            prev_out = 0

        id_prepend = next_id()
        boxes.append(box(id_prepend, "newobj",
                         text=f"prepend {param_name}",
                         numinlets=1, numoutlets=1,
                         outlettype=[""],
                         patching_rect=[xp, ctrl_y + 60, 120, 22]))
        lines.append(conn(prev_id, prev_out, id_prepend, 0))
        prepends_to_send.append(id_prepend)
        return id_toggle

    # --- LFO Rate ---
    ctrl_y = 340
    id_lfo_rate = next_id()
    boxes.append(live_dial(id_lfo_rate, "Rate", "LFO Rate",
                           minimum=0.3, maximum=20.0, initial=1.0,
                           unitstyle=3, exponent=2.0,
                           patching_rect=[50, ctrl_y, 44, 66],
                           presentation_rect=[10, y1, 44, 66]))
    id_prep_lfo_rate = next_id()
    boxes.append(box(id_prep_lfo_rate, "newobj",
                     text="prepend rate",
                     numinlets=1, numoutlets=1,
                     outlettype=[""],
                     patching_rect=[50, ctrl_y + 75, 100, 22]))
    lines.append(conn(id_lfo_rate, 0, id_prep_lfo_rate, 0))
    prepends_to_lfo.append(id_prep_lfo_rate)

    # --- LFO Delay ---
    id_lfo_delay = next_id()
    boxes.append(live_dial(id_lfo_delay, "Delay", "LFO Delay",
                           minimum=0.0, maximum=2.0, initial=0.0,
                           unitstyle=2,
                           patching_rect=[110, ctrl_y, 44, 66],
                           presentation_rect=[60, y1, 44, 66]))
    id_prep_lfo_delay = next_id()
    boxes.append(box(id_prep_lfo_delay, "newobj",
                     text="prepend delay_time",
                     numinlets=1, numoutlets=1,
                     outlettype=[""],
                     patching_rect=[110, ctrl_y + 75, 130, 22]))
    lines.append(conn(id_lfo_delay, 0, id_prep_lfo_delay, 0))
    prepends_to_lfo.append(id_prep_lfo_delay)

    # --- SAW toggle (0/1 * 0.2) ---
    ctrl_y = 340
    add_toggle_to_params("SAW", "Saw", 115, y1, initial=1,
                         param_name="saw_level",
                         scale_mode="multiply", scale_value=0.2,
                         x_patch=180)

    # --- PLS toggle (0/1 * 0.2) ---
    add_toggle_to_params("PLS", "Pulse", 145, y1, initial=1,
                         param_name="pulse_level",
                         scale_mode="multiply", scale_value=0.2,
                         x_patch=250)

    # --- SUB toggle (0/1 * 0.195) ---
    add_toggle_to_params("SUB", "Sub", 175, y1, initial=1,
                         param_name="sub_level",
                         scale_mode="multiply", scale_value=0.195,
                         x_patch=320)

    # --- Noise dial ---
    ctrl_y = 340
    add_dial_to_params("Noise", "Noise", 205, y1,
                       minimum=0.0, maximum=0.21, initial=0.0,
                       param_name="noise_level", x_patch=400)

    # --- PWM dial ---
    add_dial_to_params("PWM", "PWM", 260, y1,
                       minimum=0.0, maximum=1.0, initial=0.5,
                       param_name="pwm_amount", x_patch=460)

    # --- LFO>PWM dial ---
    add_dial_to_params("LFO>P", "LFO>PWM", 315, y1,
                       minimum=0.0, maximum=1.0, initial=0.0,
                       param_name="pwm_lfo_amount", x_patch=520)

    # --- LFO>Pitch dial ---
    add_dial_to_params("LFO>Pit", "LFO>Pitch", 370, y1,
                       minimum=0.0, maximum=1.0, initial=0.0,
                       param_name="lfo_pitch_amount", x_patch=580)

    # --- HPF menu ---
    id_hpf = next_id()
    boxes.append(live_menu(id_hpf, "HPF", "HPF",
                           items=["Off", "1", "2", "3"], initial=0,
                           patching_rect=[640, ctrl_y, 60, 20],
                           presentation_rect=[425, y1 + 20, 55, 20]))
    id_prep_hpf = next_id()
    boxes.append(box(id_prep_hpf, "newobj",
                     text="prepend hpf_mode",
                     numinlets=1, numoutlets=1,
                     outlettype=[""],
                     patching_rect=[640, ctrl_y + 30, 100, 22]))
    lines.append(conn(id_hpf, 0, id_prep_hpf, 0))
    prepends_to_send.append(id_prep_hpf)

    # --- ADSR ---
    ctrl_y = 340
    add_dial_to_params("Atk", "Attack", 490, y1,
                       minimum=0.001, maximum=3.0, initial=0.01,
                       unitstyle=2, exponent=3.0,
                       param_name="attack", x_patch=720)

    add_dial_to_params("Dec", "Decay", 540, y1,
                       minimum=0.002, maximum=12.0, initial=0.3,
                       unitstyle=2, exponent=3.0,
                       param_name="decay", x_patch=780)

    add_dial_to_params("Sus", "Sustain", 590, y1,
                       minimum=0.0, maximum=1.0, initial=0.7,
                       param_name="sustain", x_patch=840)

    add_dial_to_params("Rel", "Release", 640, y1,
                       minimum=0.002, maximum=12.0, initial=0.3,
                       unitstyle=2, exponent=3.0,
                       param_name="release_time", x_patch=900)

    # --- Chorus toggles (direct to gen~ chorus) ---
    ctrl_y = 340
    id_ch1 = next_id()
    boxes.append(live_toggle(id_ch1, "I", "Chorus I", initial=0,
                             patching_rect=[970, ctrl_y, 24, 24],
                             presentation_rect=[700, y1 + 20, 18, 18]))
    id_prep_ch1 = next_id()
    boxes.append(box(id_prep_ch1, "newobj",
                     text="prepend chorus_1",
                     numinlets=1, numoutlets=1,
                     outlettype=[""],
                     patching_rect=[970, ctrl_y + 35, 100, 22]))
    lines.append(conn(id_ch1, 0, id_prep_ch1, 0))
    prepends_to_chorus.append(id_prep_ch1)

    id_ch2 = next_id()
    boxes.append(live_toggle(id_ch2, "II", "Chorus II", initial=0,
                             patching_rect=[1040, ctrl_y, 24, 24],
                             presentation_rect=[720, y1 + 20, 18, 18]))
    id_prep_ch2 = next_id()
    boxes.append(box(id_prep_ch2, "newobj",
                     text="prepend chorus_2",
                     numinlets=1, numoutlets=1,
                     outlettype=[""],
                     patching_rect=[1040, ctrl_y + 35, 100, 22]))
    lines.append(conn(id_ch2, 0, id_prep_ch2, 0))
    prepends_to_chorus.append(id_prep_ch2)

    # ====================================================================
    # UI CONTROLS - Row 2 (y=90)
    # ====================================================================
    y2 = 90
    ctrl_y = 480

    # --- VCF Cutoff ---
    add_dial_to_params("Cutoff", "Cutoff", 10, y2,
                       minimum=0.0, maximum=1.0, initial=1.0,
                       param_name="vcf_cutoff", x_patch=50)

    # --- VCF Resonance ---
    add_dial_to_params("Reso", "Resonance", 65, y2,
                       minimum=0.0, maximum=1.0, initial=0.0,
                       param_name="vcf_resonance", x_patch=110)

    # --- VCF ENV Amount ---
    add_dial_to_params("ENV Amt", "ENV Amt", 120, y2,
                       minimum=0.0, maximum=1.0, initial=0.0,
                       param_name="vcf_env_amount", x_patch=170)

    # --- VCF ENV Polarity toggle (0->-1, 1->1) ---
    add_toggle_to_params("+/-", "+/-", 175, y2, initial=1,
                         param_name="vcf_env_polarity",
                         scale_mode="bipolar",
                         x_patch=240)

    # --- VCF LFO Amount ---
    add_dial_to_params("LFO Amt", "LFO Amt", 210, y2,
                       minimum=0.0, maximum=1.0, initial=0.0,
                       param_name="vcf_lfo_amount", x_patch=310)

    # --- VCF Key Follow ---
    add_dial_to_params("KeyFlw", "Key Follow", 265, y2,
                       minimum=0.0, maximum=1.0, initial=0.0,
                       param_name="vcf_key_follow", x_patch=370)

    # --- VCA Mode menu ---
    id_vca_mode = next_id()
    boxes.append(live_menu(id_vca_mode, "VCA", "VCA Mode",
                           items=["ENV", "Gate"], initial=0,
                           patching_rect=[440, ctrl_y, 60, 20],
                           presentation_rect=[330, y2 + 20, 60, 20]))
    id_prep_vca = next_id()
    boxes.append(box(id_prep_vca, "newobj",
                     text="prepend vca_mode",
                     numinlets=1, numoutlets=1,
                     outlettype=[""],
                     patching_rect=[440, ctrl_y + 30, 100, 22]))
    lines.append(conn(id_vca_mode, 0, id_prep_vca, 0))
    prepends_to_send.append(id_prep_vca)

    # --- VCA Level ---
    add_dial_to_params("Level", "Level", 410, y2,
                       minimum=0.0, maximum=1.0, initial=0.8,
                       param_name="vca_level", x_patch=520)

    # ====================================================================
    # Connect all prepends to their destinations
    # ====================================================================

    # prepends_to_send -> s juno_params
    for pid in prepends_to_send:
        lines.append(conn(pid, 0, id_send, 0))

    # prepends_to_lfo -> gen~ juno_lfo (first inlet accepts messages)
    for pid in prepends_to_lfo:
        lines.append(conn(pid, 0, id_gen_lfo, 0))

    # prepends_to_chorus -> gen~ juno_chorus (first inlet accepts messages)
    for pid in prepends_to_chorus:
        lines.append(conn(pid, 0, id_gen_chorus, 0))

    # ====================================================================
    # Section labels (comment boxes in presentation)
    # ====================================================================
    labels = [
        ("LFO", 20, 0, 50),
        ("DCO", 155, 0, 50),
        ("HPF", 430, 0, 40),
        ("ADSR", 530, 0, 60),
        ("CHR", 700, 0, 40),
        ("VCF", 80, 82, 60),
        ("VCA", 370, 82, 60),
    ]
    for text, x, y, w in labels:
        lid = next_id()
        boxes.append({
            "box": {
                "id": lid,
                "maxclass": "comment",
                "text": text,
                "numinlets": 1,
                "numoutlets": 0,
                "outlettype": [],
                "patching_rect": [0, 0, w, 18],
                "presentation": 1,
                "presentation_rect": [x, y, w, 18],
                "fontface": 1,
                "fontsize": 10.0,
            }
        })

    # ====================================================================
    # Assemble top-level patcher
    # ====================================================================
    patcher = {
        "patcher": {
            "fileversion": 1,
            "appversion": {
                "major": 9,
                "minor": 0,
                "revision": 9,
                "architecture": "x64",
                "modernui": 1,
            },
            "classnamespace": "box",
            "rect": [100, 100, 1200, 700],
            "openinpresentation": 1,
            "openrect": [0, 0, 740, 170],
            "devicewidth": 740,
            "default_fontsize": 10.0,
            "default_fontname": "Arial",
            "gridsize": [15.0, 15.0],
            "gridsnaponopen": 1,
            "toolbarvisible": 1,
            "boxanimatetime": 200,
            "enablehscroll": 1,
            "enablevscroll": 1,
            "devicevisible": 1,
            "latency": 0,
            "is_mpe": 0,
            "boxes": boxes,
            "lines": lines,
            "dependency_cache": [],
            "autosave": 0,
        }
    }
    return patcher


# ---------------------------------------------------------------------------
# Binary .amxd writer
# ---------------------------------------------------------------------------

def write_amxd(patcher_dict, output_path):
    """Write .amxd binary: 32-byte header + compact JSON."""
    json_bytes = json.dumps(patcher_dict, separators=(",", ":"),
                            ensure_ascii=False).encode("utf-8")

    header = bytearray()
    # bytes 0-3: "ampf"
    header += b"ampf"
    # bytes 4-7: version = 4 (uint32 LE)
    header += struct.pack("<I", 4)
    # bytes 8-11: "iiii" (Instrument)
    header += b"iiii"
    # bytes 12-15: "meta"
    header += b"meta"
    # bytes 16-19: meta chunk size = 4
    header += struct.pack("<I", 4)
    # bytes 20-23: meta data = 7
    header += struct.pack("<I", 7)
    # bytes 24-27: "ptch"
    header += b"ptch"
    # bytes 28-31: JSON length
    header += struct.pack("<I", len(json_bytes))

    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    with open(output_path, "wb") as f:
        f.write(header)
        f.write(json_bytes)

    return len(header) + len(json_bytes)


# ---------------------------------------------------------------------------
# Verification
# ---------------------------------------------------------------------------

def verify_amxd(path):
    """Read back and verify the .amxd file."""
    with open(path, "rb") as f:
        data = f.read()

    size = len(data)
    header_hex = data[:32].hex()

    # Parse header
    magic = data[0:4]
    version = struct.unpack("<I", data[4:8])[0]
    device_type = data[8:12]
    meta_tag = data[12:16]
    meta_size = struct.unpack("<I", data[16:20])[0]
    meta_data = struct.unpack("<I", data[20:24])[0]
    ptch_tag = data[24:28]
    json_len = struct.unpack("<I", data[28:32])[0]

    print(f"File: {path}")
    print(f"Size: {size} bytes")
    print(f"Header (hex): {header_hex}")
    print(f"  magic:       {magic} (expect b'ampf')")
    print(f"  version:     {version} (expect 4)")
    print(f"  device_type: {device_type} (expect b'iiii' = Instrument)")
    print(f"  meta_tag:    {meta_tag} (expect b'meta')")
    print(f"  meta_size:   {meta_size} (expect 4)")
    print(f"  meta_data:   {meta_data} (expect 7)")
    print(f"  ptch_tag:    {ptch_tag} (expect b'ptch')")
    print(f"  json_len:    {json_len} (actual JSON: {size - 32})")

    # Validate JSON
    json_bytes = data[32:]
    assert len(json_bytes) == json_len, \
        f"JSON length mismatch: header says {json_len}, got {len(json_bytes)}"

    patcher = json.loads(json_bytes)

    p = patcher["patcher"]
    n_boxes = len(p["boxes"])
    n_lines = len(p["lines"])
    print(f"\nJSON valid: YES")
    print(f"  boxes: {n_boxes}")
    print(f"  lines: {n_lines}")
    print(f"  fileversion: {p['fileversion']}")
    print(f"  appversion: {p['appversion']}")
    print(f"  openinpresentation: {p.get('openinpresentation')}")
    print(f"  devicewidth: {p.get('devicewidth')}")
    print(f"  latency: {p.get('latency')}")
    print(f"  is_mpe: {p.get('is_mpe')}")

    # Count specific object types
    classes = {}
    param_names = []
    for b in p["boxes"]:
        mc = b["box"]["maxclass"]
        classes[mc] = classes.get(mc, 0) + 1
        if "saved_attribute_attributes" in b["box"]:
            sa = b["box"]["saved_attribute_attributes"]
            if "valueof" in sa:
                ln = sa["valueof"].get("parameter_longname", "?")
                param_names.append(ln)

    print(f"\n  Object types: {dict(sorted(classes.items()))}")
    print(f"  Live parameters ({len(param_names)}): {param_names}")

    # Check gen~ objects for embedded patchers
    gen_count = 0
    gen_embedded = 0
    for b in p["boxes"]:
        txt = b["box"].get("text", "")
        if txt.startswith("gen~"):
            gen_count += 1
            if "patcher" in b["box"]:
                gen_embedded += 1
                sub = b["box"]["patcher"]
                ns = sub.get("classnamespace", "?")
                print(f"\n  gen~ (main): classnamespace={ns}, "
                      f"boxes={len(sub.get('boxes', []))}, "
                      f"lines={len(sub.get('lines', []))}")
    print(f"\n  gen~ objects: {gen_count} total, {gen_embedded} with embedded patcher")

    # Check poly~ object (should NOT have embedded patcher)
    poly_found = False
    for b in p["boxes"]:
        txt = b["box"].get("text", "")
        if "poly~" in txt:
            poly_found = True
            print(f"\n  poly~ text: \"{txt}\"")
            has_embedded = "patcher" in b["box"]
            numinlets = b["box"].get("numinlets", "?")
            numoutlets = b["box"].get("numoutlets", "?")
            outlettype = b["box"].get("outlettype", [])
            print(f"  poly~ numinlets={numinlets}, numoutlets={numoutlets}, "
                  f"outlettype={outlettype}")
            if has_embedded:
                print("  WARNING: poly~ has embedded patcher! "
                      "This will cause 'no patcher' errors.")
            else:
                print("  poly~ has NO embedded patcher: OK (uses external juno_voice.maxpat)")

    if not poly_found:
        print("\n  WARNING: No poly~ object found!")

    # Check for juno_voice.maxpat alongside the .amxd
    voice_path = os.path.join(os.path.dirname(path), "juno_voice.maxpat")
    if os.path.exists(voice_path):
        vsize = os.path.getsize(voice_path)
        print(f"\n  juno_voice.maxpat: EXISTS ({vsize} bytes)")
        # Validate it's valid JSON
        try:
            with open(voice_path, "r") as vf:
                voice_data = json.load(vf)
            vp = voice_data.get("patcher", {})
            vboxes = len(vp.get("boxes", []))
            vlines = len(vp.get("lines", []))
            vns = vp.get("classnamespace", "?")
            print(f"    classnamespace: {vns}")
            print(f"    boxes: {vboxes}, lines: {vlines}")
            # Check for gen~ with embedded code inside voice patcher
            for vb in vp.get("boxes", []):
                vtxt = vb["box"].get("text", "")
                if vtxt.startswith("gen~"):
                    vhas_p = "patcher" in vb["box"]
                    print(f"    gen~ in voice: embedded={vhas_p}")
                    if vhas_p:
                        gp = vb["box"]["patcher"]
                        print(f"      gen~ classnamespace={gp.get('classnamespace', '?')}, "
                              f"boxes={len(gp.get('boxes', []))}")
        except Exception as e:
            print(f"    WARNING: Failed to parse juno_voice.maxpat: {e}")
    else:
        print(f"\n  WARNING: juno_voice.maxpat NOT FOUND at {voice_path}")

    # Check for expr with if()
    expr_issues = []
    for b in p["boxes"]:
        txt = b["box"].get("text", "")
        if "expr" in txt and "if(" in txt:
            expr_issues.append(txt)
    if expr_issues:
        print(f"\n  WARNING: Found expr with if(): {expr_issues}")
    else:
        print("\n  No expr with if(): OK")

    # Check for @gen references
    gen_ref_issues = []
    for b in p["boxes"]:
        txt = b["box"].get("text", "")
        if "@gen" in txt:
            gen_ref_issues.append(txt)
    # Also check poly~ subpatcher
    for b in p["boxes"]:
        if "patcher" in b["box"]:
            for sb in b["box"]["patcher"].get("boxes", []):
                txt = sb["box"].get("text", "")
                if "@gen" in txt:
                    gen_ref_issues.append(f"(in subpatcher) {txt}")
    if gen_ref_issues:
        print(f"\n  WARNING: Found @gen references: {gen_ref_issues}")
    else:
        print("\n  No @gen references: OK (all code embedded)")

    # Verify no 'project' key
    if "project" in p:
        print("\n  WARNING: 'project' field present (may cause crash)")
    else:
        print("\n  No 'project' field: OK")

    # Check live.banks format
    for b in p["boxes"]:
        if b["box"].get("maxclass") == "live.banks":
            has_data = "data" in b["box"]
            has_old = "parameter_banks_list" in b["box"].get(
                "saved_attribute_attributes", {}).get("valueof", {})
            print(f"\n  live.banks: data={has_data}, old_format={has_old}")
            if has_data:
                banks = b["box"]["data"].get("banks", {})
                for k, v in sorted(banks.items()):
                    print(f"    Bank {k}: {v['name']} ({len(v['parameters'])} params)")

    print("\nVerification PASSED")
    return True


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

if __name__ == "__main__":
    base_dir = os.path.expanduser(
        "~/Music/Ableton/User Library/Presets/Instruments/"
        "Max Instrument/Juno-MFL"
    )
    output_path = os.path.join(base_dir, "Juno-MFL.amxd")
    voice_path = os.path.join(base_dir, "juno_voice.maxpat")
    json_path = os.path.join(base_dir, "Juno-MFL.maxpat")

    print("=" * 60)
    print("Juno-MFL .amxd Generator (v3 — external poly~ voice patcher)")
    print("=" * 60)

    # 1. Generate the external voice patcher (juno_voice.maxpat)
    voice_dict = build_voice_patcher()
    voice_size = write_voice_patcher(voice_dict, voice_path)
    print(f"\nWrote voice patcher: {voice_path} ({voice_size} bytes)")

    # 2. Generate the main patcher
    patcher = build_main_patcher()

    # 3. Dump debug JSON
    os.makedirs(os.path.dirname(json_path), exist_ok=True)
    with open(json_path, "w") as f:
        json.dump(patcher, f, indent=2)
    print(f"JSON debug dump: {json_path}")

    # 4. Write binary .amxd
    total_size = write_amxd(patcher, output_path)
    print(f"Wrote: {output_path} ({total_size} bytes)")

    print("\n" + "=" * 60)
    print("VERIFICATION")
    print("=" * 60)
    verify_amxd(output_path)
