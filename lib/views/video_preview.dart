import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class VideoPreview extends StatefulWidget {
  final File? media;

  const VideoPreview({super.key, required this.media});

  @override
  _VideoPreviewState createState() => _VideoPreviewState();
}

class _VideoPreviewState extends State<VideoPreview> {
  VideoPlayerController? _videoController;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    if (widget.media != null && widget.media!.path.endsWith('.mp4')) {
      _initializeVideoPlayer();
    }
  }

  Future<void> _initializeVideoPlayer() async {
    _videoController = VideoPlayerController.file(widget.media!)
      ..initialize().then((_) {
        setState(() {
          _videoController!.play();
          _isPlaying = true;
        });
      });
  }

  void _playPause() {
    setState(() {
      if (_isPlaying) {
        _videoController!.pause();
      } else {
        _videoController!.play();
      }
      _isPlaying = !_isPlaying;
    });
  }

  @override
  void dispose() {
    super.dispose();
    _videoController?.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.media != null
        ? widget.media!.path.endsWith('.mp4')
    // Video logic with controls
        ? _videoController != null && _videoController!.value.isInitialized
        ? Stack(
      alignment: Alignment.bottomCenter,
      children: [
        FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: _videoController!.value.size.width,
            height: _videoController!.value.size.height,
            child: VideoPlayer(_videoController!),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: Icon(
                _isPlaying ? Icons.pause : Icons.play_arrow,
              ),
              onPressed: _playPause,
            ),
          ],
        ),
      ],
    )
        : const CircularProgressIndicator()
    // Image logic
        : Image.file(widget.media!, fit: BoxFit.contain)
        : const Text("Select a meme");
  }
}
