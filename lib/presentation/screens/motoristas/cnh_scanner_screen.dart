import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/services/cnh_qr_parser_service.dart';

class CnhScannerScreen extends StatefulWidget {
  const CnhScannerScreen({super.key});

  @override
  State<CnhScannerScreen> createState() => _CnhScannerScreenState();
}

class _CnhScannerScreenState extends State<CnhScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
    formats: const [BarcodeFormat.qrCode],
    autoZoom: false,
  );

  bool _processado = false;
  bool _inverterVertical = false;
  bool _espelharHorizontal = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Escanear QR Code da CNH'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flip_camera_android),
            tooltip: 'Inverter imagem (180°)',
            onPressed: () {
              setState(() {
                _inverterVertical = !_inverterVertical;
                _espelharHorizontal = !_espelharHorizontal;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.cameraswitch_outlined),
            tooltip: 'Trocar câmera',
            onPressed: () => _controller.switchCamera(),
          ),
          IconButton(
            icon: const Icon(Icons.flash_on),
            tooltip: 'Alternar lanterna',
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Transform.flip(
            flipX: _espelharHorizontal,
            flipY: _inverterVertical,
            child: MobileScanner(
              controller: _controller,
              errorBuilder: (context, error) {
                final detalhe =
                    error.errorDetails?.message ?? error.errorCode.name;
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.videocam_off_outlined,
                          size: 56,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Não foi possível iniciar a câmera',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Verifique se a permissão de câmera está ativada nas configurações do aparelho.\n($detalhe)',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => _controller.start(),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Tentar novamente'),
                        ),
                      ],
                    ),
                  ),
                );
              },
              onDetect: (capture) {
                if (_processado) return;
                for (final barcode in capture.barcodes) {
                  final raw = barcode.rawValue ?? '';
                  final bytes = barcode.rawBytes;
                  if (raw.isNotEmpty || (bytes != null && bytes.isNotEmpty)) {
                    _processado = true;
                    final dados = CnhQrParserService.extrair(
                      raw,
                      rawBytes: bytes,
                    );
                    Navigator.of(context).pop(dados);
                    break;
                  }
                }
              },
            ),
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary,
                    width: 3,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              color: Colors.black87,
              padding: const EdgeInsets.all(16),
              child: const Text(
                'Mantenha o QR Code da CNH a cerca de 15–20 cm da câmera para focar.',
                style: TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
