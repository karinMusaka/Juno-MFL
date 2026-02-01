{
  "patcher": {
    "fileversion": 1,
    "appversion": {
      "major": 9,
      "minor": 0,
      "revision": 9,
      "architecture": "x64",
      "modernui": 1
    },
    "classnamespace": "box",
    "rect": [
      0,
      0,
      600,
      400
    ],
    "gridsize": [
      15.0,
      15.0
    ],
    "boxes": [
      {
        "box": {
          "id": "vobj-1",
          "maxclass": "newobj",
          "numinlets": 0,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "in 1",
          "patching_rect": [
            100,
            30,
            30,
            22
          ],
          "comment": "note vel list"
        }
      },
      {
        "box": {
          "id": "vobj-2",
          "maxclass": "newobj",
          "numinlets": 0,
          "numoutlets": 1,
          "outlettype": [
            "signal"
          ],
          "text": "in~ 2",
          "patching_rect": [
            400,
            30,
            40,
            22
          ],
          "comment": "LFO signal"
        }
      },
      {
        "box": {
          "id": "vobj-3",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "int",
            "int"
          ],
          "text": "unpack i i",
          "patching_rect": [
            100,
            80,
            80,
            22
          ]
        }
      },
      {
        "box": {
          "id": "vobj-4",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "mtof",
          "patching_rect": [
            50,
            120,
            40,
            22
          ]
        }
      },
      {
        "box": {
          "id": "vobj-5",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            "signal"
          ],
          "text": "sig~",
          "patching_rect": [
            50,
            160,
            40,
            22
          ]
        }
      },
      {
        "box": {
          "id": "vobj-6",
          "maxclass": "newobj",
          "numinlets": 2,
          "numoutlets": 1,
          "outlettype": [
            "float"
          ],
          "text": "/ 127.",
          "patching_rect": [
            170,
            120,
            50,
            22
          ]
        }
      },
      {
        "box": {
          "id": "vobj-7",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            "signal"
          ],
          "text": "sig~",
          "patching_rect": [
            170,
            160,
            40,
            22
          ]
        }
      },
      {
        "box": {
          "id": "vobj-8",
          "maxclass": "newobj",
          "numinlets": 2,
          "numoutlets": 1,
          "outlettype": [
            "int"
          ],
          "text": "> 0",
          "patching_rect": [
            270,
            120,
            40,
            22
          ]
        }
      },
      {
        "box": {
          "id": "vobj-9",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            "signal"
          ],
          "text": "sig~",
          "patching_rect": [
            270,
            160,
            40,
            22
          ]
        }
      },
      {
        "box": {
          "id": "vobj-10",
          "maxclass": "newobj",
          "numinlets": 0,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "r juno_params",
          "patching_rect": [
            400,
            150,
            90,
            22
          ]
        }
      },
      {
        "box": {
          "id": "vobj-11",
          "maxclass": "newobj",
          "text": "gen~",
          "numinlets": 4,
          "numoutlets": 1,
          "outlettype": [
            "signal"
          ],
          "patching_rect": [
            100,
            250,
            200,
            22
          ],
          "patcher": {
            "fileversion": 1,
            "appversion": {
              "major": 9,
              "minor": 0,
              "revision": 9,
              "architecture": "x64",
              "modernui": 1
            },
            "classnamespace": "dsp.gen",
            "rect": [
              0,
              0,
              600,
              500
            ],
            "bglocked": 0,
            "openinpresentation": 0,
            "default_fontsize": 12.0,
            "gridsize": [
              15.0,
              15.0
            ],
            "boxes": [
              {
                "box": {
                  "maxclass": "codebox",
                  "id": "obj-code",
                  "numinlets": 4,
                  "numoutlets": 1,
                  "outlettype": [
                    ""
                  ],
                  "patching_rect": [
                    50,
                    100,
                    500,
                    300
                  ],
                  "code": "// =====================================================\n// Juno-MFL Voice DSP — gen~ codebox\n// Roland Juno-60 Clone (Hera DSP algorithm reference)\n// =====================================================\n\n// --- Inputs ---\n// in1 = gate (0/1)\n// in2 = frequency (Hz)\n// in3 = velocity (0-1)\n\n// --- Parameters ---\n// DCO\nParam saw_level(0.2);          // Saw mix level\nParam pulse_level(0.2);        // Pulse mix level\nParam sub_level(0.195);        // Sub osc level\nParam noise_level(0.0);        // Noise level\nParam pwm_amount(0.5);         // PWM width (0-1)\nParam pwm_lfo_amount(0.0);     // LFO modulation to PWM\n\n// HPF\nParam hpf_mode(0);             // 0=off, 1=225Hz, 2=339Hz, 3=720Hz\n\n// VCF\nParam vcf_cutoff(1.0);         // 0-1, mapped to Hz internally\nParam vcf_resonance(0.0);      // 0-1\nParam vcf_env_amount(0.0);     // -1 to 1\nParam vcf_env_polarity(1);     // 1=positive, -1=negative\nParam vcf_lfo_amount(0.0);     // 0-1\nParam vcf_key_follow(0.0);     // 0-1\n\n// VCA\nParam vca_mode(0);             // 0=env, 1=gate\nParam vca_level(0.8);          // 0-1\n\n// ADSR\nParam attack(0.01);            // seconds (0.001 - 3.0)\nParam decay(0.3);              // seconds (0.002 - 12.0)\nParam sustain(0.7);            // 0-1\nParam release_time(0.3);       // seconds (0.002 - 12.0)\n\n// LFO (received from global LFO via in4)\nParam lfo_pitch_amount(0.0);   // LFO to DCO pitch\n\n// --- State (History) ---\nHistory h_phase(0);             // DCO saw phase\nHistory h_sub_phase(0);         // Sub oscillator phase\nHistory h_env_stage(0);         // 0=idle, 1=attack, 2=decay, 3=sustain, 4=release\nHistory h_env_value(0);         // Current envelope value\nHistory h_prev_gate(0);        // Previous gate for edge detection\n\n// HPF state\nHistory h_hpf_z1(0);           // HPF 1-pole state\n\n// VCF state (4-pole TPT ladder)\nHistory h_vcf_s1(0);\nHistory h_vcf_s2(0);\nHistory h_vcf_s3(0);\nHistory h_vcf_s4(0);\n\n// Pulse/Sub pole decay state (10ms time constant, Hera analog behavior)\nHistory h_pulse_pole(0);\nHistory h_sub_pole(0);\n\n// Pink noise filter state (Paul Kellet approximation)\nHistory h_pink_b0(0);\nHistory h_pink_b1(0);\nHistory h_pink_b2(0);\n\n// Velocity hold (capture on note-on, hold through release)\nHistory h_vel_hold(0);\n\n// --- Read inputs ---\ngate = in1;\nfreq = in2;\nvel = in3;\nlfo_in = in4;  // Global LFO signal (-1 to 1)\n\nsr = samplerate;\ndt = 1.0 / sr;\n\n// =====================================================\n// ADSR Envelope\n// =====================================================\n\nenv_stage = h_env_stage;\nenv_value = h_env_value;\nprev_gate = h_prev_gate;\n\n// Gate edge detection\ngate_on = (gate > 0.5) && (prev_gate <= 0.5);\ngate_off = (gate <= 0.5) && (prev_gate > 0.5);\nh_prev_gate = gate;\n\n// State transitions\nif (gate_on) {\n    env_stage = 1;  // Attack\n    h_vel_hold = vel;  // Capture velocity on note-on (hold through release)\n}\nif (gate_off && env_stage != 0) {\n    env_stage = 4;  // Release\n}\n\n// Envelope computation (exponential curves)\nif (env_stage == 1) {\n    // Attack: exponential rise\n    attack_coeff = exp(-1.0 / (max(attack, 0.001) * sr));\n    env_value = 1.0 + attack_coeff * (env_value - 1.0);\n    // Transition to decay when near target\n    if (env_value > 0.999) {\n        env_value = 1.0;\n        env_stage = 2;\n    }\n} else if (env_stage == 2) {\n    // Decay: exponential fall to sustain\n    decay_coeff = exp(-1.0 / (max(decay, 0.002) * sr));\n    env_value = sustain + decay_coeff * (env_value - sustain);\n    if (abs(env_value - sustain) < 0.0001) {\n        env_value = sustain;\n        env_stage = 3;\n    }\n} else if (env_stage == 3) {\n    // Sustain: hold\n    env_value = sustain;\n} else if (env_stage == 4) {\n    // Release: exponential fall to zero\n    release_coeff = exp(-1.0 / (max(release_time, 0.002) * sr));\n    env_value = release_coeff * env_value;\n    if (env_value < 0.0001) {\n        env_value = 0.0;\n        env_stage = 0;\n    }\n} else {\n    // Idle\n    env_value = 0.0;\n}\n\nh_env_stage = env_stage;\nh_env_value = env_value;\n\n// =====================================================\n// DCO - Digitally Controlled Oscillator\n// =====================================================\n\n// LFO pitch modulation (semitones)\npitch_mod = lfo_in * lfo_pitch_amount * 12.0;  // Up to 1 octave\nmod_freq = freq * pow(2.0, pitch_mod / 12.0);\n\n// Phase increment\nphase_inc = mod_freq / sr;\n\n// PWM modulation\npw = clamp(pwm_amount + lfo_in * pwm_lfo_amount * 0.4, 0.05, 0.95);\n\n// --- PolyBLEP function (inline) ---\n// t = phase position (0-1), dt = phase increment\n// PolyBLEP: polynomial bandlimited step\n\nphase = h_phase;\nphase += phase_inc;\n\n// Wrap phase\nif (phase >= 1.0) {\n    phase -= 1.0;\n}\n\n// --- Saw wave with PolyBLEP ---\nsaw_naive = 2.0 * phase - 1.0;\n\n// PolyBLEP correction at discontinuity (phase near 0/1)\nsaw_blep = 0.0;\nt_saw = phase / phase_inc;\nif (phase < phase_inc) {\n    // Just after discontinuity\n    saw_blep = t_saw + t_saw - t_saw * t_saw - 1.0;\n} else if (phase > 1.0 - phase_inc) {\n    // Just before discontinuity\n    t_saw = (phase - 1.0) / phase_inc;\n    saw_blep = t_saw * t_saw + t_saw + t_saw + 1.0;\n}\nsaw_out = saw_naive - saw_blep;\n\n// --- Pulse wave with PolyBLEP ---\npulse_naive = phase < pw ? 1.0 : -1.0;\n\n// PolyBLEP at rising edge (phase = 0)\npulse_blep1 = 0.0;\nif (phase < phase_inc) {\n    t_p1 = phase / phase_inc;\n    pulse_blep1 = t_p1 + t_p1 - t_p1 * t_p1 - 1.0;\n} else if (phase > 1.0 - phase_inc) {\n    t_p1 = (phase - 1.0) / phase_inc;\n    pulse_blep1 = t_p1 * t_p1 + t_p1 + t_p1 + 1.0;\n}\n\n// PolyBLEP at falling edge (phase = pw)\npulse_blep2 = 0.0;\nt_pw = phase - pw;\nif (t_pw >= 0.0 && t_pw < phase_inc) {\n    t_p2 = t_pw / phase_inc;\n    pulse_blep2 = t_p2 + t_p2 - t_p2 * t_p2 - 1.0;\n} else if (t_pw < 0.0 && t_pw > -phase_inc) {\n    t_p2 = t_pw / phase_inc;\n    pulse_blep2 = t_p2 * t_p2 + t_p2 + t_p2 + 1.0;\n}\npulse_raw = pulse_naive + pulse_blep1 - pulse_blep2;\n\n// Pole decay (10ms time constant) — analog capacitor behavior (Hera)\npole_coeff = exp(-1.0 / (0.01 * sr));\nh_pulse_pole = pulse_raw + pole_coeff * (h_pulse_pole - pulse_raw);\npulse_out = h_pulse_pole;\n\n// --- Sub oscillator (-1 octave square wave) ---\nsub_phase = h_sub_phase;\nsub_phase += phase_inc * 0.5;\nif (sub_phase >= 1.0) {\n    sub_phase -= 1.0;\n}\nsub_out = sub_phase < 0.5 ? 1.0 : -1.0;\n\n// PolyBLEP on sub\nsub_blep = 0.0;\nsub_inc = phase_inc * 0.5;\nif (sub_phase < sub_inc) {\n    t_sub = sub_phase / sub_inc;\n    sub_blep = t_sub + t_sub - t_sub * t_sub - 1.0;\n} else if (sub_phase > 1.0 - sub_inc) {\n    t_sub = (sub_phase - 1.0) / sub_inc;\n    sub_blep = t_sub * t_sub + t_sub + t_sub + 1.0;\n}\n// Second edge at 0.5\nt_sub2_pos = sub_phase - 0.5;\nsub_blep2 = 0.0;\nif (t_sub2_pos >= 0.0 && t_sub2_pos < sub_inc) {\n    t_s2 = t_sub2_pos / sub_inc;\n    sub_blep2 = t_s2 + t_s2 - t_s2 * t_s2 - 1.0;\n} else if (t_sub2_pos < 0.0 && t_sub2_pos > -sub_inc) {\n    t_s2 = t_sub2_pos / sub_inc;\n    sub_blep2 = t_s2 * t_s2 + t_s2 + t_s2 + 1.0;\n}\nsub_raw = sub_out + sub_blep - sub_blep2;\n\n// Pole decay on sub (same 10ms time constant as pulse)\nh_sub_pole = sub_raw + pole_coeff * (h_sub_pole - sub_raw);\nsub_out = h_sub_pole;\n\nh_sub_phase = sub_phase;\nh_phase = phase;\n\n// --- Noise (Pink, Paul Kellet 3dB/octave filter) ---\nwhite = noise();\nh_pink_b0 = 0.99886 * h_pink_b0 + white * 0.0555179;\nh_pink_b1 = 0.99332 * h_pink_b1 + white * 0.0750759;\nh_pink_b2 = 0.96900 * h_pink_b2 + white * 0.1538520;\nnoise_out = (h_pink_b0 + h_pink_b1 + h_pink_b2 + white * 0.5362) * 0.2;\n\n// --- DCO Mix ---\ndco_out = saw_out * saw_level\n        + pulse_out * pulse_level\n        + sub_out * sub_level\n        + noise_out * noise_level;\n\n// Auto gain compensation (Hera formula)\nlsum = saw_level + pulse_level + sub_level + noise_level;\ngain_comp = 0.26 / (0.26 + (max(lsum, 0.26) - 0.26) * 0.3);\ndco_out = dco_out * gain_comp;\n\n// =====================================================\n// HPF - High Pass Filter (1-pole)\n// =====================================================\n\n// Fixed cutoff frequencies for modes\nhpf_freq = 0.0;\nif (hpf_mode >= 0.5 && hpf_mode < 1.5) {\n    hpf_freq = 225.0;\n} else if (hpf_mode >= 1.5 && hpf_mode < 2.5) {\n    hpf_freq = 339.0;\n} else if (hpf_mode >= 2.5) {\n    hpf_freq = 720.0;\n}\n\nhpf_out = dco_out;\nif (hpf_freq > 0.0) {\n    // 1-pole LPF coefficient\n    hpf_g = tan(PI * hpf_freq / sr);\n    hpf_G = hpf_g / (1.0 + hpf_g);\n\n    // TPT 1-pole LPF\n    hpf_v = (dco_out - h_hpf_z1) * hpf_G;\n    hpf_lp = hpf_v + h_hpf_z1;\n    h_hpf_z1 = hpf_lp + hpf_v;\n\n    // HPF = input - LPF, with gain compensation (Hera)\n    hpf_gain = min(hpf_mode * 1.33, 1.0);  // ~1.0/1.33/1.0 per mode\n    hpf_out = (dco_out - hpf_lp) / max(1.0 - hpf_gain * 0.3, 0.5);\n} else {\n    h_hpf_z1 = 0.0;\n}\n\n// =====================================================\n// VCF - Voltage Controlled Filter (4-pole TPT Ladder)\n// IR3109 emulation with tanh nonlinearity\n// =====================================================\n\n// Cutoff frequency calculation\n// vcf_cutoff: 0-1 mapped exponentially to 20Hz - 20kHz\nbase_cutoff = 20.0 * pow(1000.0, vcf_cutoff);\n\n// Envelope modulation\nenv_mod = env_value * vcf_env_amount * vcf_env_polarity * 8000.0;\n\n// LFO modulation\nlfo_mod = lfo_in * vcf_lfo_amount * 4000.0;\n\n// Key follow (relative to middle C = 261.6Hz)\nkey_mod = (mod_freq - 261.6) * vcf_key_follow;\n\n// Final cutoff with clamp\nfc = clamp(base_cutoff + env_mod + lfo_mod + key_mod, 20.0, min(20000.0, sr * 0.45));\n\n// TPT coefficient (linear approximation matching Hera JpcVCF)\ng = PI * fc / sr;\nG = g / (1.0 + g);\n\n// Resonance (k = 0 to 3.9, Hera value — prevents runaway self-oscillation)\nk = vcf_resonance * 3.9;\n\n// Retrieve state\ns1 = h_vcf_s1;\ns2 = h_vcf_s2;\ns3 = h_vcf_s3;\ns4 = h_vcf_s4;\n\n// 4-pole TPT ladder with tanh nonlinearity\n// Feedback path estimate (using previous state for zero-delay approximation)\nfeedback_est = s4;\n\n// Input with resonance feedback\n// tanh approximation: x * (27 + x*x) / (27 + 9*x*x)\nu_raw = hpf_out - k * feedback_est;\nu_x = u_raw * 0.5;\nu = u_x * (27.0 + u_x * u_x) / (27.0 + 9.0 * u_x * u_x);  // tanh approx\n\n// Stage 1 (linear cascade — tanh only on feedback, matching Hera JpcVCF)\nv1 = (u - s1) * G;\nlp1 = v1 + s1;\ns1 = lp1 + v1;\n\n// Stage 2\nv2 = (lp1 - s2) * G;\nlp2 = v2 + s2;\ns2 = lp2 + v2;\n\n// Stage 3\nv3 = (lp2 - s3) * G;\nlp3 = v3 + s3;\ns3 = lp3 + v3;\n\n// Stage 4\nv4 = (lp3 - s4) * G;\nlp4 = v4 + s4;\ns4 = lp4 + v4;\n\n// Store state\nh_vcf_s1 = s1;\nh_vcf_s2 = s2;\nh_vcf_s3 = s3;\nh_vcf_s4 = s4;\n\nvcf_out = lp4;\n\n// =====================================================\n// VCA - Voltage Controlled Amplifier\n// =====================================================\n\n// VCA mode: envelope or gate\nvca_env = vca_mode < 0.5 ? env_value : (gate > 0.5 ? 1.0 : 0.0);\nvca_out = vcf_out * vca_env * vca_level * h_vel_hold;\n\n// --- Output ---\nout1 = vca_out;"
                }
              },
              {
                "box": {
                  "maxclass": "newobj",
                  "text": "in 1 @comment gate",
                  "id": "obj-in1",
                  "numinlets": 0,
                  "numoutlets": 1,
                  "outlettype": [
                    ""
                  ],
                  "patching_rect": [
                    50,
                    30,
                    100,
                    22
                  ]
                }
              },
              {
                "box": {
                  "maxclass": "newobj",
                  "text": "in 2 @comment freq",
                  "id": "obj-in2",
                  "numinlets": 0,
                  "numoutlets": 1,
                  "outlettype": [
                    ""
                  ],
                  "patching_rect": [
                    170,
                    30,
                    100,
                    22
                  ]
                }
              },
              {
                "box": {
                  "maxclass": "newobj",
                  "text": "in 3 @comment vel",
                  "id": "obj-in3",
                  "numinlets": 0,
                  "numoutlets": 1,
                  "outlettype": [
                    ""
                  ],
                  "patching_rect": [
                    290,
                    30,
                    100,
                    22
                  ]
                }
              },
              {
                "box": {
                  "maxclass": "newobj",
                  "text": "in 4 @comment lfo",
                  "id": "obj-in4",
                  "numinlets": 0,
                  "numoutlets": 1,
                  "outlettype": [
                    ""
                  ],
                  "patching_rect": [
                    410,
                    30,
                    100,
                    22
                  ]
                }
              },
              {
                "box": {
                  "maxclass": "newobj",
                  "text": "out 1",
                  "id": "obj-out1",
                  "numinlets": 1,
                  "numoutlets": 0,
                  "outlettype": [],
                  "patching_rect": [
                    50,
                    450,
                    50,
                    22
                  ]
                }
              }
            ],
            "lines": [
              {
                "patchline": {
                  "source": [
                    "obj-in1",
                    0
                  ],
                  "destination": [
                    "obj-code",
                    0
                  ]
                }
              },
              {
                "patchline": {
                  "source": [
                    "obj-in2",
                    0
                  ],
                  "destination": [
                    "obj-code",
                    1
                  ]
                }
              },
              {
                "patchline": {
                  "source": [
                    "obj-in3",
                    0
                  ],
                  "destination": [
                    "obj-code",
                    2
                  ]
                }
              },
              {
                "patchline": {
                  "source": [
                    "obj-in4",
                    0
                  ],
                  "destination": [
                    "obj-code",
                    3
                  ]
                }
              },
              {
                "patchline": {
                  "source": [
                    "obj-code",
                    0
                  ],
                  "destination": [
                    "obj-out1",
                    0
                  ]
                }
              }
            ]
          },
          "saved_object_attributes": {
            "description": "",
            "globalpatchername": "",
            "tags": ""
          }
        }
      },
      {
        "box": {
          "id": "vobj-12",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 0,
          "outlettype": [],
          "text": "out~ 1",
          "patching_rect": [
            100,
            320,
            42,
            22
          ],
          "comment": "voice output"
        }
      },
      {
        "box": {
          "id": "vobj-13",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "int",
            "int"
          ],
          "text": "thispoly~",
          "patching_rect": [
            400,
            250,
            70,
            22
          ]
        }
      }
    ],
    "lines": [
      {
        "patchline": {
          "source": [
            "vobj-1",
            0
          ],
          "destination": [
            "vobj-3",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "vobj-3",
            0
          ],
          "destination": [
            "vobj-4",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "vobj-4",
            0
          ],
          "destination": [
            "vobj-5",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "vobj-3",
            1
          ],
          "destination": [
            "vobj-6",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "vobj-6",
            0
          ],
          "destination": [
            "vobj-7",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "vobj-3",
            1
          ],
          "destination": [
            "vobj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "vobj-8",
            0
          ],
          "destination": [
            "vobj-9",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "vobj-9",
            0
          ],
          "destination": [
            "vobj-11",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "vobj-5",
            0
          ],
          "destination": [
            "vobj-11",
            1
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "vobj-7",
            0
          ],
          "destination": [
            "vobj-11",
            2
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "vobj-2",
            0
          ],
          "destination": [
            "vobj-11",
            3
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "vobj-10",
            0
          ],
          "destination": [
            "vobj-11",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "vobj-11",
            0
          ],
          "destination": [
            "vobj-12",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "vobj-8",
            0
          ],
          "destination": [
            "vobj-13",
            0
          ]
        }
      }
    ]
  }
}