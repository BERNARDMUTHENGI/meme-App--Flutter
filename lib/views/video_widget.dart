import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class VideoWidget extends StatefulWidget {
  final String videoPath;
  const VideoWidget({super.key, required this.videoPath});

  @override
  _VideoWidgetState createState() => _VideoWidgetState();
}

class _VideoWidgetState extends State<VideoWidget> {
  late VideoPlayerController _controller;
  bool _isPlaying = false;
  bool _isMuted = false;
  late ValueNotifier<Duration> _currentPositionNotifier;

  // Skip time interval (e.g., 10 seconds forward)
  final Duration _skipDuration = const Duration(seconds: 10);

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.network(widget.videoPath)
      ..initialize().then((_) {
        setState(() {});
        _controller.play();
        _isPlaying = true;
      });

    _currentPositionNotifier = ValueNotifier(Duration.zero);
    _controller.addListener(() {
      _currentPositionNotifier.value = _controller.value.position;
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Ensure video maintains its aspect ratio across different screens
        double aspectRatio = _controller.value.isInitialized
            ? _controller.value.aspectRatio
            : 16 / 9; // Default to a common aspect ratio if not initialized

        return Center(
          child: _controller.value.isInitialized
              ? AspectRatio(
            aspectRatio: aspectRatio,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                VideoPlayer(_controller),
                _buildControlsOverlay(),
                VideoProgressIndicator(
                  _controller,
                  allowScrubbing: true,
                  colors: VideoProgressColors(
                    playedColor: Colors.blue,
                    bufferedColor: Colors.grey,
                    backgroundColor: Colors.black.withOpacity(0.3),
                  ),
                ),
              ],
            ),
          )
              : const Center(
            child: CircularProgressIndicator(),
          ),
        );
      },
    );
  }

  // Play/Pause toggle
  void _togglePlayPause() {
    setState(() {
      if (_isPlaying) {
        _controller.pause();
      } else {
        _controller.play();
      }
      _isPlaying = !_isPlaying;
    });
  }

  // Mute/Unmute toggle
  void _toggleMute() {
    setState(() {
      if (_isMuted) {
        _controller.setVolume(1.0);
      } else {
        _controller.setVolume(0.0);
      }
      _isMuted = !_isMuted;
    });
  }

  // Skip forward by a certain duration
  void _skipForward() {
    final currentPosition = _controller.value.position;
    final newPosition = currentPosition + _skipDuration;
    if (newPosition <= _controller.value.duration) {
      _controller.seekTo(newPosition);
    } else {
      _controller.seekTo(_controller.value.duration);
    }
  }

  // Build controls overlay
  Widget _buildControlsOverlay() {
    return Positioned(
      bottom: 20,
      left: 10,
      right: 10,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: Icon(
              _isPlaying ? Icons.pause : Icons.play_arrow,
              color: Colors.white,
            ),
            onPressed: _togglePlayPause,
          ),
          IconButton(
            icon: Icon(
              _isMuted ? Icons.volume_off : Icons.volume_up,
              color: Colors.white,
            ),
            onPressed: _toggleMute,
          ),
          IconButton(
            icon: const Icon(
              Icons.fast_forward,
              color: Colors.white,
            ),
            onPressed: _skipForward,
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _currentPositionNotifier.dispose();
    super.dispose();
  }
}
