import 'package:flutter/material.dart';

class ProductDetailPage extends StatelessWidget {
  final String deviceId;
  const ProductDetailPage(this.deviceId, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Produk')),
      body: const Center(child: Text('Detail Produk (Dalam Pengembangan)')),
    );
  }
}
