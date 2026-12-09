import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/services/cnh_qr_parser_service.dart';

class CnhScannerScreen extends StatefulWidget {
  const CnhScannerScreen({super.key});

  @override
  State<CnhScannerScreen> createState() => _CnhScannerScreenState();
}

class _CnhScannerScreenState extends State<CnhScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _processado = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Escanear QR Code da CNH'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            tooltip: 'Alternar lanterna',
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: (capture) {
              if (_processado) return;
              for (final barcode in capture.barcodes) {
                final raw = barcode.rawValue;
                if (raw != null && raw.isNotEmpty) {
                  _processado = true;
                  final dados = CnhQrParserService.extrair(raw);
                  Navigator.of(context).pop(dados);
                  break;
                }
              }
            },
          ),
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 3,
                ),
                borderRadius: BorderRadius.circular(16),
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
                'Aponte a câmera para o QR Code no verso da CNH física ou no PDF da CNH Digital (CDT).',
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
