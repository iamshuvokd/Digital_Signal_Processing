DSP Term Project - Removing Hum and Whistle Noise from Speech

HOW TO RUN
  1. Open MATLAB (needs Signal Processing Toolbox) or GNU Octave (signal package).
  2. Run code/main_dsp_project.m
  The script rewrites the files in audio/, figures/ and results/.

  Results in the report were produced with GNU Octave 11.3.0.  MATLAB has not
  been tested; its random noise differs, so SNR values may differ slightly.

FOLDERS
  code/     main_dsp_project.m  main script
            denoise.m           notch filters + Butterworth low-pass
            notch_design.m      IIR notch by pole-zero placement
            snr_db.m            signal-to-noise ratio
            spectrum_db.m       FFT amplitude spectrum
            plot_spectrogram.m  short-time Fourier transform plot
            save_figure.m       PNG export
            make_speech.ps1     creates the test recording (Windows)
  data/     clean_speech.wav    synthetic speech (Windows text-to-speech)
  audio/    original, noisy, filtered, downsampled and reconstructed signals
  figures/  time-domain, FFT, filter response, spectrogram and experiment plots
  results/  results.txt         all SNR values
  report/   DSP_TermProject.pptx
