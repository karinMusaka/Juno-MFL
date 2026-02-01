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
      100,
      100,
      1200,
      700
    ],
    "openinpresentation": 1,
    "openrect": [
      0,
      0,
      740,
      170
    ],
    "devicewidth": 740,
    "default_fontsize": 10.0,
    "default_fontname": "Arial",
    "gridsize": [
      15.0,
      15.0
    ],
    "gridsnaponopen": 1,
    "toolbarvisible": 1,
    "boxanimatetime": 200,
    "enablehscroll": 1,
    "enablevscroll": 1,
    "devicevisible": 1,
    "latency": 0,
    "is_mpe": 0,
    "boxes": [
      {
        "box": {
          "id": "obj-1",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            "int"
          ],
          "text": "midiin",
          "patching_rect": [
            50,
            30,
            50,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-2",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 8,
          "outlettype": [
            "",
            "",
            "",
            "",
            "",
            "",
            "",
            ""
          ],
          "text": "midiparse",
          "patching_rect": [
            50,
            65,
            80,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-3",
          "maxclass": "newobj",
          "text": "gen~",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            "signal"
          ],
          "patching_rect": [
            300,
            100,
            130,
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
                  "numinlets": 1,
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
                  "code": "// =====================================================\n// Juno-MFL Global LFO \u2014 gen~ codebox\n// Triangle wave, 0.3-20Hz, with delay fade-in\n// =====================================================\n\n// --- Parameters ---\nParam rate(1.0);            // LFO frequency in Hz (0.3 - 20)\nParam delay_time(0.0);      // Delay before LFO starts (0 - 2 seconds)\n\n// --- State ---\nHistory h_phase(0);          // LFO phase accumulator\nHistory h_delay_env(0);      // Delay fade-in envelope\nHistory h_triggered(0);      // Whether any note is active\n\n// --- Input ---\n// in1 = gate signal (max of all voices, >0 = at least one note)\ngate = in1;\n\nsr = samplerate;\ndt = 1.0 / sr;\n\n// Clamp rate\nlfo_rate = clamp(rate, 0.3, 20.0);\n\n// Delay envelope (exponential fade-in when triggered)\ntriggered = h_triggered;\ndelay_env = h_delay_env;\n\nif (gate > 0.5 && triggered < 0.5) {\n    // Note on: reset delay envelope\n    triggered = 1.0;\n    delay_env = 0.0;\n}\nif (gate <= 0.5) {\n    triggered = 0.0;\n}\n\n// Fade-in: exponential approach to 1.0\nif (triggered > 0.5 && delay_time > 0.001) {\n    delay_coeff = exp(-1.0 / (max(delay_time, 0.001) * sr));\n    delay_env = 1.0 + delay_coeff * (delay_env - 1.0);\n} else if (triggered > 0.5) {\n    delay_env = 1.0;\n}\n\nh_triggered = triggered;\nh_delay_env = delay_env;\n\n// Triangle wave LFO\nphase = h_phase;\nphase += lfo_rate * dt;\nif (phase >= 1.0) {\n    phase -= 1.0;\n}\nh_phase = phase;\n\n// Triangle: ramp up 0-0.5, ramp down 0.5-1.0, output -1 to 1\ntri = phase < 0.5 ? (4.0 * phase - 1.0) : (3.0 - 4.0 * phase);\n\n// Apply delay envelope\nlfo_out = tri * delay_env;\n\n// --- Output ---\nout1 = lfo_out;"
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
          "id": "obj-4",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend midinote",
          "patching_rect": [
            50,
            100,
            110,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-5",
          "maxclass": "newobj",
          "text": "poly~ juno_voice 6 @steal 1",
          "numinlets": 2,
          "numoutlets": 2,
          "outlettype": [
            "signal",
            ""
          ],
          "patching_rect": [
            50,
            150,
            250,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-6",
          "maxclass": "newobj",
          "text": "gen~",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "signal",
            "signal"
          ],
          "patching_rect": [
            50,
            210,
            150,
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
                  "numinlets": 1,
                  "numoutlets": 2,
                  "outlettype": [
                    "",
                    ""
                  ],
                  "patching_rect": [
                    50,
                    100,
                    500,
                    300
                  ],
                  "code": "// =====================================================\n// Juno-MFL BBD Chorus \u2014 gen~ codebox\n// 3-mode stereo chorus (Hera parameter reference)\n// =====================================================\n// Mode I:   0.513 Hz tri LFO, delay 1.54-5.15ms(L) / 1.51-5.40ms(R), R inverted\n// Mode II:  0.863 Hz tri LFO, same delay ranges, R inverted\n// Mode I+II: 9.75 Hz sine LFO, delay 3.22-3.56ms(L) / 3.28-3.65ms(R), mono\n\n// --- Parameters ---\nParam chorus_1(0);          // Mode I toggle (0/1)\nParam chorus_2(0);          // Mode II toggle (0/1)\n\n// --- State ---\nHistory h_lfo_phase(0);     // Chorus LFO phase\nHistory h_aa_z1(0);         // AA filter stage 1 state\nHistory h_aa_z2(0);         // AA filter stage 2 state\nHistory h_aa_z3(0);         // AA filter stage 3 state\nHistory h_aa_z4(0);         // AA filter stage 4 state\n\n// --- Delay lines ---\n// Max delay = 6ms at 96kHz = 576 samples; use 1024 for safety\nDelay del_L(1024);\nDelay del_R(1024);\n\n// --- Input ---\n// in1 = mono input signal\ninput = in1;\n\nsr = samplerate;\ndt = 1.0 / sr;\n\n// Determine active mode\nmode1 = chorus_1 > 0.5;\nmode2 = chorus_2 > 0.5;\nboth = mode1 && mode2;\nactive = mode1 || mode2;\n\n// --- BBD Anti-aliasing: 10kHz 4-pole LPF on input (Hera uses 4-pole) ---\naa_g = tan(PI * 10000.0 / sr);\naa_G = aa_g / (1.0 + aa_g);\n\n// Stage 1\naa_v1 = (input - h_aa_z1) * aa_G;\naa_lp1 = aa_v1 + h_aa_z1;\nh_aa_z1 = aa_lp1 + aa_v1;\n\n// Stage 2\naa_v2 = (aa_lp1 - h_aa_z2) * aa_G;\naa_lp2 = aa_v2 + h_aa_z2;\nh_aa_z2 = aa_lp2 + aa_v2;\n\n// Stage 3\naa_v3 = (aa_lp2 - h_aa_z3) * aa_G;\naa_lp3 = aa_v3 + h_aa_z3;\nh_aa_z3 = aa_lp3 + aa_v3;\n\n// Stage 4\naa_v4 = (aa_lp3 - h_aa_z4) * aa_G;\naa_lp4 = aa_v4 + h_aa_z4;\nh_aa_z4 = aa_lp4 + aa_v4;\n\nfiltered_input = aa_lp4;\n\n// --- LFO ---\nlfo_phase = h_lfo_phase;\n\n// Select LFO rate based on mode\nlfo_rate = 0.0;\nif (both) {\n    lfo_rate = 9.75;\n} else if (mode2) {\n    lfo_rate = 0.863;\n} else if (mode1) {\n    lfo_rate = 0.513;\n}\n\nlfo_phase += lfo_rate * dt;\nif (lfo_phase >= 1.0) {\n    lfo_phase -= 1.0;\n}\nh_lfo_phase = lfo_phase;\n\n// LFO waveform: triangle for Mode I/II, sine for Mode I+II\nlfo_val = 0.0;\nif (both) {\n    lfo_val = sin(TWOPI * lfo_phase);\n} else {\n    lfo_val = lfo_phase < 0.5 ? (4.0 * lfo_phase - 1.0) : (3.0 - 4.0 * lfo_phase);\n}\n\n// --- Delay time calculation ---\n// lfo_val ranges -1 to 1, map to delay range\n// Convert ms to samples\n\ndelay_L_ms = 0.0;\ndelay_R_ms = 0.0;\n\nif (both) {\n    // Mode I+II: narrow modulation\n    delay_L_center = (3.22 + 3.56) * 0.5;  // 3.39ms\n    delay_L_depth = (3.56 - 3.22) * 0.5;   // 0.17ms\n    delay_R_center = (3.28 + 3.65) * 0.5;  // 3.465ms\n    delay_R_depth = (3.65 - 3.28) * 0.5;   // 0.185ms\n\n    delay_L_ms = delay_L_center + lfo_val * delay_L_depth;\n    delay_R_ms = delay_R_center + lfo_val * delay_R_depth;\n} else {\n    // Mode I or II: wide modulation\n    delay_L_center = (1.54 + 5.15) * 0.5;  // 3.345ms\n    delay_L_depth = (5.15 - 1.54) * 0.5;   // 1.805ms\n    delay_R_center = (1.51 + 5.40) * 0.5;  // 3.455ms\n    delay_R_depth = (5.40 - 1.51) * 0.5;   // 1.945ms\n\n    delay_L_ms = delay_L_center + lfo_val * delay_L_depth;\n    delay_R_ms = delay_R_center + lfo_val * delay_R_depth;\n}\n\ndelay_L_samps = delay_L_ms * sr * 0.001;\ndelay_R_samps = delay_R_ms * sr * 0.001;\n\n// --- Write to delay lines ---\ndel_L.write(filtered_input);\ndel_R.write(filtered_input);\n\n// --- Read from delay lines (Hermite cubic interpolation) ---\n// gen~ codebox Delay.read() uses linear interp by default.\n// Manual 4-point Hermite for BBD quality.\n\n// Left channel\nd_L_int = floor(delay_L_samps);\nd_L_frac = delay_L_samps - d_L_int;\nxm1_L = del_L.read(d_L_int - 1);\nx0_L = del_L.read(d_L_int);\nx1_L = del_L.read(d_L_int + 1);\nx2_L = del_L.read(d_L_int + 2);\nc_L = (x1_L - xm1_L) * 0.5;\nv_L = x0_L - x1_L;\nw_L = c_L + v_L;\na_L = w_L + v_L + (x2_L - x0_L) * 0.5;\nwet_L = ((a_L * d_L_frac - w_L - a_L) * d_L_frac + c_L) * d_L_frac + x0_L;\n\n// Right channel\nd_R_int = floor(delay_R_samps);\nd_R_frac = delay_R_samps - d_R_int;\nxm1_R = del_R.read(d_R_int - 1);\nx0_R = del_R.read(d_R_int);\nx1_R = del_R.read(d_R_int + 1);\nx2_R = del_R.read(d_R_int + 2);\nc_R = (x1_R - xm1_R) * 0.5;\nv_R = x0_R - x1_R;\nw_R = c_R + v_R;\na_R = w_R + v_R + (x2_R - x0_R) * 0.5;\nwet_R = ((a_R * d_R_frac - w_R - a_R) * d_R_frac + c_R) * d_R_frac + x0_R;\n\n// --- Stereo processing ---\n// Mode I/II: R phase inverted\n// Mode I+II: mono (no inversion)\nif (!both) {\n    wet_R = -wet_R;\n}\n\n// --- Mix ---\ndry_gain = 0.83;\n\nif (active) {\n    // Wet/Dry 1:1 mix\n    out1 = input * dry_gain + wet_L;\n    out2 = input * dry_gain + wet_R;\n} else {\n    // Bypass: mono to both channels\n    out1 = input;\n    out2 = input;\n}"
                }
              },
              {
                "box": {
                  "maxclass": "newobj",
                  "text": "in 1 @comment mono_in",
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
              },
              {
                "box": {
                  "maxclass": "newobj",
                  "text": "out 2",
                  "id": "obj-out2",
                  "numinlets": 1,
                  "numoutlets": 0,
                  "outlettype": [],
                  "patching_rect": [
                    170,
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
                    "obj-code",
                    0
                  ],
                  "destination": [
                    "obj-out1",
                    0
                  ]
                }
              },
              {
                "patchline": {
                  "source": [
                    "obj-code",
                    1
                  ],
                  "destination": [
                    "obj-out2",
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
          "id": "obj-7",
          "maxclass": "newobj",
          "numinlets": 2,
          "numoutlets": 0,
          "outlettype": [],
          "text": "plugout~ 1 2",
          "patching_rect": [
            50,
            270,
            80,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-8",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 0,
          "outlettype": [],
          "text": "s juno_params",
          "patching_rect": [
            600,
            450,
            85,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-9",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "autopattr @autoname 1",
          "patching_rect": [
            650,
            30,
            120,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-10",
          "maxclass": "live.dial",
          "varname": "LFO Rate",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "",
            "float"
          ],
          "patching_rect": [
            50,
            340,
            44,
            66
          ],
          "presentation": 1,
          "presentation_rect": [
            10,
            10,
            44,
            66
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "LFO Rate",
              "parameter_shortname": "Rate",
              "parameter_type": 0,
              "parameter_mmin": 0.3,
              "parameter_mmax": 20.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                1.0
              ],
              "parameter_unitstyle": 3,
              "parameter_exponent": 2.0
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-11",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend rate",
          "patching_rect": [
            50,
            415,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-12",
          "maxclass": "live.dial",
          "varname": "LFO Delay",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "",
            "float"
          ],
          "patching_rect": [
            110,
            340,
            44,
            66
          ],
          "presentation": 1,
          "presentation_rect": [
            60,
            10,
            44,
            66
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "LFO Delay",
              "parameter_shortname": "Delay",
              "parameter_type": 0,
              "parameter_mmin": 0.0,
              "parameter_mmax": 2.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                0.0
              ],
              "parameter_unitstyle": 2
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-13",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend delay_time",
          "patching_rect": [
            110,
            415,
            130,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-14",
          "maxclass": "live.toggle",
          "varname": "Saw",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "patching_rect": [
            180,
            340,
            24,
            24
          ],
          "presentation": 1,
          "presentation_rect": [
            115,
            30,
            24,
            24
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "Saw",
              "parameter_shortname": "SAW",
              "parameter_type": 2,
              "parameter_mmax": 1.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                1
              ],
              "parameter_enum": [
                "off",
                "on"
              ]
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-15",
          "maxclass": "newobj",
          "numinlets": 2,
          "numoutlets": 1,
          "outlettype": [
            "float"
          ],
          "text": "* 0.2",
          "patching_rect": [
            180,
            375,
            80,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-16",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend saw_level",
          "patching_rect": [
            180,
            400,
            120,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-17",
          "maxclass": "live.toggle",
          "varname": "Pulse",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "patching_rect": [
            250,
            340,
            24,
            24
          ],
          "presentation": 1,
          "presentation_rect": [
            145,
            30,
            24,
            24
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "Pulse",
              "parameter_shortname": "PLS",
              "parameter_type": 2,
              "parameter_mmax": 1.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                1
              ],
              "parameter_enum": [
                "off",
                "on"
              ]
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-18",
          "maxclass": "newobj",
          "numinlets": 2,
          "numoutlets": 1,
          "outlettype": [
            "float"
          ],
          "text": "* 0.2",
          "patching_rect": [
            250,
            375,
            80,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-19",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend pulse_level",
          "patching_rect": [
            250,
            400,
            120,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-20",
          "maxclass": "live.toggle",
          "varname": "Sub",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "patching_rect": [
            320,
            340,
            24,
            24
          ],
          "presentation": 1,
          "presentation_rect": [
            175,
            30,
            24,
            24
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "Sub",
              "parameter_shortname": "SUB",
              "parameter_type": 2,
              "parameter_mmax": 1.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                1
              ],
              "parameter_enum": [
                "off",
                "on"
              ]
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-21",
          "maxclass": "newobj",
          "numinlets": 2,
          "numoutlets": 1,
          "outlettype": [
            "float"
          ],
          "text": "* 0.195",
          "patching_rect": [
            320,
            375,
            80,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-22",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend sub_level",
          "patching_rect": [
            320,
            400,
            120,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-23",
          "maxclass": "live.dial",
          "varname": "Noise",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "",
            "float"
          ],
          "patching_rect": [
            400,
            340,
            44,
            66
          ],
          "presentation": 1,
          "presentation_rect": [
            205,
            10,
            44,
            66
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "Noise",
              "parameter_shortname": "Noise",
              "parameter_type": 0,
              "parameter_mmin": 0.0,
              "parameter_mmax": 0.21,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                0.0
              ],
              "parameter_unitstyle": 1
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-24",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend noise_level",
          "patching_rect": [
            400,
            415,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-25",
          "maxclass": "live.dial",
          "varname": "PWM",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "",
            "float"
          ],
          "patching_rect": [
            460,
            340,
            44,
            66
          ],
          "presentation": 1,
          "presentation_rect": [
            260,
            10,
            44,
            66
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "PWM",
              "parameter_shortname": "PWM",
              "parameter_type": 0,
              "parameter_mmin": 0.0,
              "parameter_mmax": 1.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                0.5
              ],
              "parameter_unitstyle": 1
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-26",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend pwm_amount",
          "patching_rect": [
            460,
            415,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-27",
          "maxclass": "live.dial",
          "varname": "LFO>PWM",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "",
            "float"
          ],
          "patching_rect": [
            520,
            340,
            44,
            66
          ],
          "presentation": 1,
          "presentation_rect": [
            315,
            10,
            44,
            66
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "LFO>PWM",
              "parameter_shortname": "LFO>P",
              "parameter_type": 0,
              "parameter_mmin": 0.0,
              "parameter_mmax": 1.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                0.0
              ],
              "parameter_unitstyle": 1
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-28",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend pwm_lfo_amount",
          "patching_rect": [
            520,
            415,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-29",
          "maxclass": "live.dial",
          "varname": "LFO>Pitch",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "",
            "float"
          ],
          "patching_rect": [
            580,
            340,
            44,
            66
          ],
          "presentation": 1,
          "presentation_rect": [
            370,
            10,
            44,
            66
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "LFO>Pitch",
              "parameter_shortname": "LFO>Pit",
              "parameter_type": 0,
              "parameter_mmin": 0.0,
              "parameter_mmax": 1.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                0.0
              ],
              "parameter_unitstyle": 1
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-30",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend lfo_pitch_amount",
          "patching_rect": [
            580,
            415,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-31",
          "maxclass": "live.menu",
          "varname": "HPF",
          "numinlets": 1,
          "numoutlets": 3,
          "outlettype": [
            "",
            "",
            "float"
          ],
          "patching_rect": [
            640,
            340,
            60,
            20
          ],
          "presentation": 1,
          "presentation_rect": [
            425,
            30,
            55,
            20
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "HPF",
              "parameter_shortname": "HPF",
              "parameter_type": 2,
              "parameter_mmax": 3.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                0
              ],
              "parameter_enum": [
                "Off",
                "1",
                "2",
                "3"
              ]
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-32",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend hpf_mode",
          "patching_rect": [
            640,
            370,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-33",
          "maxclass": "live.dial",
          "varname": "Attack",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "",
            "float"
          ],
          "patching_rect": [
            720,
            340,
            44,
            66
          ],
          "presentation": 1,
          "presentation_rect": [
            490,
            10,
            44,
            66
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "Attack",
              "parameter_shortname": "Atk",
              "parameter_type": 0,
              "parameter_mmin": 0.001,
              "parameter_mmax": 3.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                0.01
              ],
              "parameter_unitstyle": 2,
              "parameter_exponent": 3.0
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-34",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend attack",
          "patching_rect": [
            720,
            415,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-35",
          "maxclass": "live.dial",
          "varname": "Decay",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "",
            "float"
          ],
          "patching_rect": [
            780,
            340,
            44,
            66
          ],
          "presentation": 1,
          "presentation_rect": [
            540,
            10,
            44,
            66
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "Decay",
              "parameter_shortname": "Dec",
              "parameter_type": 0,
              "parameter_mmin": 0.002,
              "parameter_mmax": 12.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                0.3
              ],
              "parameter_unitstyle": 2,
              "parameter_exponent": 3.0
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-36",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend decay",
          "patching_rect": [
            780,
            415,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-37",
          "maxclass": "live.dial",
          "varname": "Sustain",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "",
            "float"
          ],
          "patching_rect": [
            840,
            340,
            44,
            66
          ],
          "presentation": 1,
          "presentation_rect": [
            590,
            10,
            44,
            66
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "Sustain",
              "parameter_shortname": "Sus",
              "parameter_type": 0,
              "parameter_mmin": 0.0,
              "parameter_mmax": 1.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                0.7
              ],
              "parameter_unitstyle": 1
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-38",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend sustain",
          "patching_rect": [
            840,
            415,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-39",
          "maxclass": "live.dial",
          "varname": "Release",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "",
            "float"
          ],
          "patching_rect": [
            900,
            340,
            44,
            66
          ],
          "presentation": 1,
          "presentation_rect": [
            640,
            10,
            44,
            66
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "Release",
              "parameter_shortname": "Rel",
              "parameter_type": 0,
              "parameter_mmin": 0.002,
              "parameter_mmax": 12.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                0.3
              ],
              "parameter_unitstyle": 2,
              "parameter_exponent": 3.0
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-40",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend release_time",
          "patching_rect": [
            900,
            415,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-41",
          "maxclass": "live.toggle",
          "varname": "Chorus I",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "patching_rect": [
            970,
            340,
            24,
            24
          ],
          "presentation": 1,
          "presentation_rect": [
            700,
            30,
            18,
            18
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "Chorus I",
              "parameter_shortname": "I",
              "parameter_type": 2,
              "parameter_mmax": 1.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                0
              ],
              "parameter_enum": [
                "off",
                "on"
              ]
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-42",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend chorus_1",
          "patching_rect": [
            970,
            375,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-43",
          "maxclass": "live.toggle",
          "varname": "Chorus II",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "patching_rect": [
            1040,
            340,
            24,
            24
          ],
          "presentation": 1,
          "presentation_rect": [
            720,
            30,
            18,
            18
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "Chorus II",
              "parameter_shortname": "II",
              "parameter_type": 2,
              "parameter_mmax": 1.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                0
              ],
              "parameter_enum": [
                "off",
                "on"
              ]
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-44",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend chorus_2",
          "patching_rect": [
            1040,
            375,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-45",
          "maxclass": "live.dial",
          "varname": "Cutoff",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "",
            "float"
          ],
          "patching_rect": [
            50,
            480,
            44,
            66
          ],
          "presentation": 1,
          "presentation_rect": [
            10,
            90,
            44,
            66
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "Cutoff",
              "parameter_shortname": "Cutoff",
              "parameter_type": 0,
              "parameter_mmin": 0.0,
              "parameter_mmax": 1.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                1.0
              ],
              "parameter_unitstyle": 1
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-46",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend vcf_cutoff",
          "patching_rect": [
            50,
            555,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-47",
          "maxclass": "live.dial",
          "varname": "Resonance",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "",
            "float"
          ],
          "patching_rect": [
            110,
            480,
            44,
            66
          ],
          "presentation": 1,
          "presentation_rect": [
            65,
            90,
            44,
            66
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "Resonance",
              "parameter_shortname": "Reso",
              "parameter_type": 0,
              "parameter_mmin": 0.0,
              "parameter_mmax": 1.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                0.0
              ],
              "parameter_unitstyle": 1
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-48",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend vcf_resonance",
          "patching_rect": [
            110,
            555,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-49",
          "maxclass": "live.dial",
          "varname": "ENV Amt",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "",
            "float"
          ],
          "patching_rect": [
            170,
            480,
            44,
            66
          ],
          "presentation": 1,
          "presentation_rect": [
            120,
            90,
            44,
            66
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "ENV Amt",
              "parameter_shortname": "ENV Amt",
              "parameter_type": 0,
              "parameter_mmin": 0.0,
              "parameter_mmax": 1.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                0.0
              ],
              "parameter_unitstyle": 1
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-50",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend vcf_env_amount",
          "patching_rect": [
            170,
            555,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-51",
          "maxclass": "live.toggle",
          "varname": "+/-",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "patching_rect": [
            240,
            480,
            24,
            24
          ],
          "presentation": 1,
          "presentation_rect": [
            175,
            110,
            24,
            24
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "+/-",
              "parameter_shortname": "+/-",
              "parameter_type": 2,
              "parameter_mmax": 1.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                1
              ],
              "parameter_enum": [
                "off",
                "on"
              ]
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-52",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "expr $i1 * 2 - 1",
          "patching_rect": [
            240,
            515,
            120,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-53",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend vcf_env_polarity",
          "patching_rect": [
            240,
            540,
            120,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-54",
          "maxclass": "live.dial",
          "varname": "LFO Amt",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "",
            "float"
          ],
          "patching_rect": [
            310,
            480,
            44,
            66
          ],
          "presentation": 1,
          "presentation_rect": [
            210,
            90,
            44,
            66
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "LFO Amt",
              "parameter_shortname": "LFO Amt",
              "parameter_type": 0,
              "parameter_mmin": 0.0,
              "parameter_mmax": 1.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                0.0
              ],
              "parameter_unitstyle": 1
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-55",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend vcf_lfo_amount",
          "patching_rect": [
            310,
            555,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-56",
          "maxclass": "live.dial",
          "varname": "Key Follow",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "",
            "float"
          ],
          "patching_rect": [
            370,
            480,
            44,
            66
          ],
          "presentation": 1,
          "presentation_rect": [
            265,
            90,
            44,
            66
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "Key Follow",
              "parameter_shortname": "KeyFlw",
              "parameter_type": 0,
              "parameter_mmin": 0.0,
              "parameter_mmax": 1.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                0.0
              ],
              "parameter_unitstyle": 1
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-57",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend vcf_key_follow",
          "patching_rect": [
            370,
            555,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-58",
          "maxclass": "live.menu",
          "varname": "VCA Mode",
          "numinlets": 1,
          "numoutlets": 3,
          "outlettype": [
            "",
            "",
            "float"
          ],
          "patching_rect": [
            440,
            480,
            60,
            20
          ],
          "presentation": 1,
          "presentation_rect": [
            330,
            110,
            60,
            20
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "VCA Mode",
              "parameter_shortname": "VCA",
              "parameter_type": 2,
              "parameter_mmax": 1.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                0
              ],
              "parameter_enum": [
                "ENV",
                "Gate"
              ]
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-59",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend vca_mode",
          "patching_rect": [
            440,
            510,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-60",
          "maxclass": "live.dial",
          "varname": "Level",
          "numinlets": 1,
          "numoutlets": 2,
          "outlettype": [
            "",
            "float"
          ],
          "patching_rect": [
            520,
            480,
            44,
            66
          ],
          "presentation": 1,
          "presentation_rect": [
            410,
            90,
            44,
            66
          ],
          "parameter_enable": 1,
          "saved_attribute_attributes": {
            "valueof": {
              "parameter_longname": "Level",
              "parameter_shortname": "Level",
              "parameter_type": 0,
              "parameter_mmin": 0.0,
              "parameter_mmax": 1.0,
              "parameter_initial_enable": 1,
              "parameter_initial": [
                0.8
              ],
              "parameter_unitstyle": 1
            }
          }
        }
      },
      {
        "box": {
          "id": "obj-61",
          "maxclass": "newobj",
          "numinlets": 1,
          "numoutlets": 1,
          "outlettype": [
            ""
          ],
          "text": "prepend vca_level",
          "patching_rect": [
            520,
            555,
            100,
            22
          ]
        }
      },
      {
        "box": {
          "id": "obj-62",
          "maxclass": "comment",
          "text": "LFO",
          "numinlets": 1,
          "numoutlets": 0,
          "outlettype": [],
          "patching_rect": [
            0,
            0,
            50,
            18
          ],
          "presentation": 1,
          "presentation_rect": [
            20,
            0,
            50,
            18
          ],
          "fontface": 1,
          "fontsize": 10.0
        }
      },
      {
        "box": {
          "id": "obj-63",
          "maxclass": "comment",
          "text": "DCO",
          "numinlets": 1,
          "numoutlets": 0,
          "outlettype": [],
          "patching_rect": [
            0,
            0,
            50,
            18
          ],
          "presentation": 1,
          "presentation_rect": [
            155,
            0,
            50,
            18
          ],
          "fontface": 1,
          "fontsize": 10.0
        }
      },
      {
        "box": {
          "id": "obj-64",
          "maxclass": "comment",
          "text": "HPF",
          "numinlets": 1,
          "numoutlets": 0,
          "outlettype": [],
          "patching_rect": [
            0,
            0,
            40,
            18
          ],
          "presentation": 1,
          "presentation_rect": [
            430,
            0,
            40,
            18
          ],
          "fontface": 1,
          "fontsize": 10.0
        }
      },
      {
        "box": {
          "id": "obj-65",
          "maxclass": "comment",
          "text": "ADSR",
          "numinlets": 1,
          "numoutlets": 0,
          "outlettype": [],
          "patching_rect": [
            0,
            0,
            60,
            18
          ],
          "presentation": 1,
          "presentation_rect": [
            530,
            0,
            60,
            18
          ],
          "fontface": 1,
          "fontsize": 10.0
        }
      },
      {
        "box": {
          "id": "obj-66",
          "maxclass": "comment",
          "text": "CHR",
          "numinlets": 1,
          "numoutlets": 0,
          "outlettype": [],
          "patching_rect": [
            0,
            0,
            40,
            18
          ],
          "presentation": 1,
          "presentation_rect": [
            700,
            0,
            40,
            18
          ],
          "fontface": 1,
          "fontsize": 10.0
        }
      },
      {
        "box": {
          "id": "obj-67",
          "maxclass": "comment",
          "text": "VCF",
          "numinlets": 1,
          "numoutlets": 0,
          "outlettype": [],
          "patching_rect": [
            0,
            0,
            60,
            18
          ],
          "presentation": 1,
          "presentation_rect": [
            80,
            82,
            60,
            18
          ],
          "fontface": 1,
          "fontsize": 10.0
        }
      },
      {
        "box": {
          "id": "obj-68",
          "maxclass": "comment",
          "text": "VCA",
          "numinlets": 1,
          "numoutlets": 0,
          "outlettype": [],
          "patching_rect": [
            0,
            0,
            60,
            18
          ],
          "presentation": 1,
          "presentation_rect": [
            370,
            82,
            60,
            18
          ],
          "fontface": 1,
          "fontsize": 10.0
        }
      }
    ],
    "lines": [
      {
        "patchline": {
          "source": [
            "obj-1",
            0
          ],
          "destination": [
            "obj-2",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-2",
            0
          ],
          "destination": [
            "obj-4",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-4",
            0
          ],
          "destination": [
            "obj-5",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-3",
            0
          ],
          "destination": [
            "obj-5",
            1
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-5",
            0
          ],
          "destination": [
            "obj-6",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-6",
            0
          ],
          "destination": [
            "obj-7",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-6",
            1
          ],
          "destination": [
            "obj-7",
            1
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-10",
            0
          ],
          "destination": [
            "obj-11",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-12",
            0
          ],
          "destination": [
            "obj-13",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-14",
            0
          ],
          "destination": [
            "obj-15",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-15",
            0
          ],
          "destination": [
            "obj-16",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-17",
            0
          ],
          "destination": [
            "obj-18",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-18",
            0
          ],
          "destination": [
            "obj-19",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-20",
            0
          ],
          "destination": [
            "obj-21",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-21",
            0
          ],
          "destination": [
            "obj-22",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-23",
            0
          ],
          "destination": [
            "obj-24",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-25",
            0
          ],
          "destination": [
            "obj-26",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-27",
            0
          ],
          "destination": [
            "obj-28",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-29",
            0
          ],
          "destination": [
            "obj-30",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-31",
            0
          ],
          "destination": [
            "obj-32",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-33",
            0
          ],
          "destination": [
            "obj-34",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-35",
            0
          ],
          "destination": [
            "obj-36",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-37",
            0
          ],
          "destination": [
            "obj-38",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-39",
            0
          ],
          "destination": [
            "obj-40",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-41",
            0
          ],
          "destination": [
            "obj-42",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-43",
            0
          ],
          "destination": [
            "obj-44",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-45",
            0
          ],
          "destination": [
            "obj-46",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-47",
            0
          ],
          "destination": [
            "obj-48",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-49",
            0
          ],
          "destination": [
            "obj-50",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-51",
            0
          ],
          "destination": [
            "obj-52",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-52",
            0
          ],
          "destination": [
            "obj-53",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-54",
            0
          ],
          "destination": [
            "obj-55",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-56",
            0
          ],
          "destination": [
            "obj-57",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-58",
            0
          ],
          "destination": [
            "obj-59",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-60",
            0
          ],
          "destination": [
            "obj-61",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-16",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-19",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-22",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-24",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-26",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-28",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-30",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-32",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-34",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-36",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-38",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-40",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-46",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-48",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-50",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-53",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-55",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-57",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-59",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-61",
            0
          ],
          "destination": [
            "obj-8",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-11",
            0
          ],
          "destination": [
            "obj-3",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-13",
            0
          ],
          "destination": [
            "obj-3",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-42",
            0
          ],
          "destination": [
            "obj-6",
            0
          ]
        }
      },
      {
        "patchline": {
          "source": [
            "obj-44",
            0
          ],
          "destination": [
            "obj-6",
            0
          ]
        }
      }
    ],
    "dependency_cache": [],
    "autosave": 0
  }
}