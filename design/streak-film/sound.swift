import AVFoundation
// sound in.mp4 track.wav out.mp4 : lays the track under the picture without encoding the picture again
@main struct M { static func main() async throws {
 let a=CommandLine.arguments; let c=AVMutableComposition(); let v=AVURLAsset(url:URL(fileURLWithPath:a[1])), s=AVURLAsset(url:URL(fileURLWithPath:a[2]))
 let vt=try await v.loadTracks(withMediaType:.video)[0], r=try await vt.load(.timeRange), st=try await s.loadTracks(withMediaType:.audio)[0], sr=try await st.load(.timeRange)
 try c.addMutableTrack(withMediaType:.video,preferredTrackID:1)!.insertTimeRange(r,of:vt,at:.zero)
 try c.addMutableTrack(withMediaType:.audio,preferredTrackID:2)!.insertTimeRange(CMTimeRange(start:.zero,duration:min(r.duration,sr.duration)),of:st,at:.zero)
 let u=URL(fileURLWithPath:a[3]); try? FileManager.default.removeItem(at:u)
 let rd=try AVAssetReader(asset:c), w=try AVAssetWriter(outputURL:u,fileType:.mp4); w.shouldOptimizeForNetworkUse=true
 let vf=try await c.tracks(withMediaType:.video)[0].load(.formatDescriptions)[0]
 let vo=AVAssetReaderTrackOutput(track:c.tracks(withMediaType:.video)[0],outputSettings:nil), ao=AVAssetReaderTrackOutput(track:c.tracks(withMediaType:.audio)[0],outputSettings:[AVFormatIDKey:kAudioFormatLinearPCM])
 let vi=AVAssetWriterInput(mediaType:.video,outputSettings:nil,sourceFormatHint:vf), ai=AVAssetWriterInput(mediaType:.audio,outputSettings:[AVFormatIDKey:kAudioFormatMPEG4AAC,AVSampleRateKey:44100,AVNumberOfChannelsKey:1,AVEncoderBitRateKey:128000])
 for o in [vo,ao]{rd.add(o)}; for i in [vi,ai]{i.expectsMediaDataInRealTime=false; w.add(i)}
 rd.startReading(); w.startWriting(); w.startSession(atSourceTime:.zero)
 var vd=false, ad=false
 while !vd || !ad { if !vd, vi.isReadyForMoreMediaData { if let b=vo.copyNextSampleBuffer(){vi.append(b)} else {vd=true; vi.markAsFinished()} }
  if !ad, ai.isReadyForMoreMediaData { if let b=ao.copyNextSampleBuffer(){ai.append(b)} else {ad=true; ai.markAsFinished()} }; usleep(200) }
 await w.finishWriting(); print(a[3],w.status == .completed,w.error as Any)
}}
