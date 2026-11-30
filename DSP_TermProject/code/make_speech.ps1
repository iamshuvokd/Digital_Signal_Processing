# Creates the clean test recording (synthetic speech, 16 kHz, 16-bit, mono)
# using the text-to-speech engine built into Windows.
Add-Type -AssemblyName System.Speech
$out = Join-Path $PSScriptRoot '..\data\clean_speech.wav'
New-Item -ItemType Directory -Force (Split-Path $out) | Out-Null

$format = New-Object System.Speech.AudioFormat.SpeechAudioFormatInfo(
    16000,
    [System.Speech.AudioFormat.AudioBitsPerSample]::Sixteen,
    [System.Speech.AudioFormat.AudioChannel]::Mono)

$voice = New-Object System.Speech.Synthesis.SpeechSynthesizer
$voice.SelectVoice('Microsoft Zira Desktop')
$voice.SetOutputToWaveFile($out, $format)
$voice.Speak('Digital signal processing helps us remove noise from speech. ' +
             'Six sharp sounds should stay clear after filtering.')
$voice.Dispose()
