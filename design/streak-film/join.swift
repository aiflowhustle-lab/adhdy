import AVFoundation
// join out seg seg ... -> H.264 High, 60 fps
@main struct J { static func main() async throws {
 let a=CommandLine.arguments; let comp=AVMutableComposition(); let tr=comp.addMutableTrack(withMediaType:.video,preferredTrackID:1)!
 var at=CMTime.zero
 for s in a[2...]{ let x=AVURLAsset(url:URL(fileURLWithPath:s)); let v=try await x.loadTracks(withMediaType:.video)[0]; let r=try await v.load(.timeRange); try tr.insertTimeRange(r,of:v,at:at); at=at+r.duration }
 let rd=try AVAssetReader(asset:comp); let o=AVAssetReaderTrackOutput(track:tr,outputSettings:[kCVPixelBufferPixelFormatTypeKey as String:kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange]); rd.add(o)
 let u=URL(fileURLWithPath:a[1]); try? FileManager.default.removeItem(at:u)
 let w=try AVAssetWriter(outputURL:u,fileType:.mp4); w.shouldOptimizeForNetworkUse=true
 let i=AVAssetWriterInput(mediaType:.video,outputSettings:[AVVideoCodecKey:AVVideoCodecType.h264,AVVideoWidthKey:1206,AVVideoHeightKey:2622,
  AVVideoColorPropertiesKey:[AVVideoColorPrimariesKey:AVVideoColorPrimaries_ITU_R_709_2,AVVideoTransferFunctionKey:AVVideoTransferFunction_IEC_sRGB,AVVideoYCbCrMatrixKey:AVVideoYCbCrMatrix_ITU_R_709_2],
  AVVideoCompressionPropertiesKey:[AVVideoAverageBitRateKey:38_000_000,AVVideoProfileLevelKey:AVVideoProfileLevelH264HighAutoLevel,AVVideoExpectedSourceFrameRateKey:60,AVVideoMaxKeyFrameIntervalKey:60]])
 w.add(i); rd.startReading(); w.startWriting(); w.startSession(atSourceTime:.zero); var n=0
 while let b=o.copyNextSampleBuffer(){ while !i.isReadyForMoreMediaData{usleep(1000)}; i.append(b); n+=1 }
 i.markAsFinished(); await w.finishWriting(); print("joined",n,at.seconds,w.status == .completed,w.error as Any)
}}
