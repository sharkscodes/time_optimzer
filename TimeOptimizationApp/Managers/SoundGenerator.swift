import Foundation
import AVFoundation
import AudioToolbox

class SoundGenerator {
    static func generateAlarmSound() -> URL? {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let audioFilename = documentsPath.appendingPathComponent("generated_alarm.wav")
        
        // Check if file already exists
        if FileManager.default.fileExists(atPath: audioFilename.path) {
            return audioFilename
        }
        
        // Generate a simple beep sound
        let sampleRate: Double = 44100
        let duration: Double = 1.0
        let frequency: Double = 800 // Hz
        let amplitude: Float = 0.5
        
        let frameCount = Int(sampleRate * duration)
        
        guard let audioFile = try? AVAudioFile(
            forWriting: audioFilename,
            settings: [
                AVFormatIDKey: kAudioFormatLinearPCM,
                AVSampleRateKey: sampleRate,
                AVNumberOfChannelsKey: 1,
                AVLinearPCMBitDepthKey: 16,
                AVLinearPCMIsFloatKey: false,
                AVLinearPCMIsBigEndianKey: false
            ]
        ) else {
            print("Could not create audio file")
            return nil
        }
        
        guard let buffer = AVAudioPCMBuffer(
            pcmFormat: audioFile.processingFormat,
            frameCapacity: AVAudioFrameCount(frameCount)
        ) else {
            print("Could not create audio buffer")
            return nil
        }
        
        buffer.frameLength = AVAudioFrameCount(frameCount)
        
        let channelData = buffer.floatChannelData![0]
        for frame in 0..<frameCount {
            let time = Double(frame) / sampleRate
            let sample = sin(2.0 * Double.pi * frequency * time) * Double(amplitude)
            channelData[frame] = Float(sample)
        }
        
        do {
            try audioFile.write(from: buffer)
            print("Generated alarm sound at: \(audioFilename.path)")
            return audioFilename
        } catch {
            print("Could not write audio file: \(error)")
            return nil
        }
    }
}