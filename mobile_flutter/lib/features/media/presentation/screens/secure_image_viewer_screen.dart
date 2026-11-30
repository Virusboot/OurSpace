import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../../core/crypto/e2ee_crypto_service.dart';
import '../../../../core/security/native_security_service.dart';
import '../../../../shared/widgets/security_overlay.dart';

class SecureImageViewerScreen extends StatefulWidget {
  final String imageUri;
  final bool isViewOnce;
  final bool isDarkMode;
  final VoidCallback onClose;

  const SecureImageViewerScreen({
    Key? key,
    required this.imageUri,
    required this.isViewOnce,
    this.isDarkMode = false,
    required this.onClose,
  }) : super(key: key);

  @override
  State<SecureImageViewerScreen> createState() => _SecureImageViewerScreenState();
}

class _SecureImageViewerScreenState extends State<SecureImageViewerScreen> {
  Uint8List? _inMemoryBuffer;

  @override
  void initState() {
    super.initState();
    NativeSecurityService.enableFlagSecure();
    _inMemoryBuffer = Uint8List.fromList(widget.imageUri.codeUnits);
  }

  @override
  void dispose() {
    NativeSecurityService.disableFlagSecure();
    if (_inMemoryBuffer != null) {
      E2EECryptoService.wipeBuffer(_inMemoryBuffer!);
      _inMemoryBuffer = null;
    }
    super.dispose();
  }

  Uint8List? _decodedBytes;

  Uint8List? _resolveImageBytes() {
    if (_decodedBytes != null) return _decodedBytes;
    final src = widget.imageUri;
    if (src.startsWith('data:image')) {
      try {
        _decodedBytes = base64Decode(src.split(',').last);
        return _decodedBytes;
      } catch (_) {}
    } else if (src.length > 80 && !src.contains('/') && !src.startsWith('http')) {
      try {
        _decodedBytes = base64Decode(src);
        return _decodedBytes;
      } catch (_) {}
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDarkMode;
    final bgCol = isDark ? Colors.black : const Color(0xFF0F172A);
    final txtCol = Colors.white;
    final memBytes = _resolveImageBytes();
    final fileExists = memBytes == null && File(widget.imageUri).existsSync();

    return SecurityOverlay(
      isSensitive: true,
      child: Scaffold(
        backgroundColor: bgCol,
        appBar: AppBar(
          backgroundColor: Colors.black.withValues(alpha: 0.6),
          elevation: 0,
          title: Text(
            widget.isViewOnce ? '🔒 View-Once Media' : 'Photo Viewer',
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: txtCol),
            onPressed: widget.onClose,
          ),
        ),
        body: SafeArea(
          child: Center(
            child: memBytes != null
                ? InteractiveViewer(
                    maxScale: 4.0,
                    minScale: 0.8,
                    child: Image.memory(
                      memBytes,
                      fit: BoxFit.contain,
                      width: double.infinity,
                      height: double.infinity,
                    ),
                  )
                : fileExists
                    ? InteractiveViewer(
                        maxScale: 4.0,
                        minScale: 0.8,
                        child: Image.file(
                          File(widget.imageUri),
                          fit: BoxFit.contain,
                          width: double.infinity,
                          height: double.infinity,
                        ),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(widget.isViewOnce ? Icons.visibility_off_rounded : Icons.image_rounded, size: 64, color: const Color(0xFF7B2FBE)),
                          const SizedBox(height: 16),
                          Text('Secure Media Attachment', style: TextStyle(color: txtCol, fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 32.0),
                            child: Text(
                              'Media file unavailable on this device.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
          ),
        ),
      ),
    );
  }
}
