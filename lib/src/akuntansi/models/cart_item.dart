// [FILE BARU: lib/src/akuntansi/models/cart_item.dart]

import 'package:produk_coba_coba/src/inventori/models/produk.dart';

// Class helper ini untuk mengelola state keranjang belanja di UI
class CartItem {
  final Produk produk;
  int quantity;

  CartItem({
    required this.produk,
    this.quantity = 1,
  });

  // Helper untuk menambah jumlah
  void increment() {
    quantity++;
  }

  // Helper untuk mengurangi jumlah
  // Mengembalikan true jika jumlahnya jadi nol
  bool decrement() {
    quantity--;
    return quantity <= 0;
  }

  // Helper untuk menghitung subtotal
  double get subtotal {
    return (produk.hargaJual ?? 0.0) * quantity;
  }
}