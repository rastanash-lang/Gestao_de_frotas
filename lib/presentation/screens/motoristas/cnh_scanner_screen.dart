import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../../core/services/cnh_qr_parser_service.dart';

class CnhScannerScreen extends StatefulWidget {
  const CnhScannerScreen({super.key});

  @override
  State<CnhScannerScreen> createState() => _CnhScannerScreenState();
}

class _CnhScannerScreenState extends State<CnhScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );

  bool _processado = false;
  bool _inverterVertical = false;
  bool _espelharHorizontal = false;
  double _zoom = 0.25; // Leve zoom inicial (ideal para QR Code pequeno da CNH)

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.setZoomScale(_zoom);
    });
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _controller.dispose();
    super.dispose();
  }

  void _processarLeitura(BarcodeCapture capture) {
    if (_processado) return;

    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue ?? '';
      final bytes = barcode.rawBytes;

      if (raw.isNotEmpty || (bytes != null && bytes.isNotEmpty)) {
        _processado = true;
        HapticFeedback.mediumImpact();

        final dados = CnhQrParserService.extrair(
          raw,
          rawBytes: bytes,
        );

        if (!mounted) return;
        Navigator.of(context).pop(dados);
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scannerWidget = MobileScanner(
      controller: _controller,
      onDetect: _processarLeitura,
      errorBuilder: (context, error, child) {
        final detalhe = error.errorDetails?.message ?? error.errorCode.name;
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
    );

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
          if (_inverterVertical || _espelharHorizontal)
            Transform.flip(
              flipX: _espelharHorizontal,
              flipY: _inverterVertical,
              child: scannerWidget,
            )
          else
            scannerWidget,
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.zoom_out, color: Colors.white70, size: 20),
                      Expanded(
                        child: Slider(
                          value: _zoom,
                          min: 0.0,
                          max: 0.8,
                          onChanged: (val) {
                            setState(() => _zoom = val);
                            _controller.setZoomScale(val);
                          },
                        ),
                      ),
                      const Icon(Icons.zoom_in, color: Colors.white70, size: 20),
                    ],
                  ),
                  const Text(
                    'Aproxime o QR Code da CNH dentro do quadrado e ajuste o zoom se precisar focar.',
                    style: TextStyle(color: Colors.white, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
