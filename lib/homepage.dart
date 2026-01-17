import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

final GlobalKey _kategoriKey = GlobalKey();

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final supabase = Supabase.instance.client;
  bool _hasShownLoginNotif = false;

  final nameController = TextEditingController();
  final priceController = TextEditingController();
  final stokController = TextEditingController();
  final deskripsiController = TextEditingController();
  final kategoriController = TextEditingController();
  final searchController = TextEditingController();
  Widget _input({
    required TextEditingController controller,
    required String label,
    IconData? icon,
    String? hint,
    int maxLines = 1,
    TextInputType keyboard = TextInputType.text,
    List<TextInputFormatter>? formatters,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        inputFormatters: formatters,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: icon != null ? Icon(icon) : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }

  final picker = ImagePicker();
  String? imageUrl;

  bool isUploading = false;
  bool isSaving = false;

  int bottomIndex = 0;

  List<Map<String, dynamic>> allProducts = [];
  final List<String> kategoriList = [
    'Pengereman',
    'Shok',
    'ecu',
    'Lampu',
    'Arm',
  ];
  void showLoginNotif() {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (_) => Positioned(
        left: 16,
        right: 16,
        bottom: 65, // 👈 pas ndhukur bottom nav
        child: Material(
          color: Colors.green,
          borderRadius: BorderRadius.circular(12),
          elevation: 6,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            child: Row(
              children: const [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 10),
                Text(
                  'Login berhasil Sebagai Admin',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);

    Future.delayed(const Duration(seconds: 3), () {
      entry.remove();
    });
  }

  @override
  void initState() {
    super.initState();
    loadProducts();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_hasShownLoginNotif) {
        _hasShownLoginNotif = true;
        showLoginNotif(); // 🔥 WAJIB DIPANGGIL
      }
    });
  }

  Future<void> loadProducts() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    final data = await supabase
        .from('Produk')
        .select()
        .eq('user_id', user.id)
        .order('Produkid', ascending: false);

    setState(() {
      allProducts = List<Map<String, dynamic>>.from(data);
    });
  }

  void showLogoutConfirm() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Logout'),
        content: const Text('Yakin ingin logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await supabase.auth.signOut();
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> filterProducts() {
    final q = searchController.text.toLowerCase();
    if (q.isEmpty) return allProducts;

    return allProducts.where((p) {
      final nama = (p['NamaProduk'] ?? '').toString().toLowerCase();
      final kat = (p['Kategori'] ?? '').toString().toLowerCase();
      return nama.contains(q) || kat.contains(q);
    }).toList();
  }

  void showKategoriPicker() async {
    final RenderBox box =
        _kategoriKey.currentContext!.findRenderObject() as RenderBox;

    final Offset position = box.localToGlobal(Offset.zero);
    final Size size = box.size;

    final selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy + size.height, // 👈 PAS NING ISOR
        position.dx + size.width,
        0,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      items: kategoriList
          .map((k) => PopupMenuItem<String>(value: k, child: Text(k)))
          .toList(),
    );

    if (selected != null) {
      setState(() {
        kategoriController.text = selected;
      });
    }
  }

  Future<void> pickAndUploadImage() async {
    if (isUploading) return;
    setState(() => isUploading = true);

    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) {
      setState(() => isUploading = false);
      return;
    }

    final bytes = await picked.readAsBytes();
    final fileName = '${DateTime.now().millisecondsSinceEpoch}_${picked.name}';

    await supabase.storage
        .from('produk')
        .uploadBinary(
          fileName,
          bytes,
          fileOptions: const FileOptions(upsert: true),
        );

    // kasih jeda dikit biar storage siap (penting di HP)
    await Future.delayed(const Duration(milliseconds: 300));

    if (!mounted) return;

    setState(() {
      imageUrl = supabase.storage.from('produk').getPublicUrl(fileName);
      isUploading = false;
    });
  }

  Future<void> printStrukPdf(Map<String, dynamic> p) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.all(8),
        build: (_) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // ===== HEADER TOKO =====
              pw.Center(
                child: pw.Text(
                  'TOKO MAJU JAYA',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  'Jl. Raya No. 123',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Text('=============================='),

              // ===== INFO TRANSAKSI =====
              pw.Text(
                'Tanggal : ${DateTime.now().toString().substring(0, 16)}',
                style: const pw.TextStyle(fontSize: 8),
              ),
              pw.SizedBox(height: 4),
              pw.Text('=============================='),

              // ===== ITEM =====
              pw.Text(p['NamaProduk'], style: const pw.TextStyle(fontSize: 9)),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('1 x', style: const pw.TextStyle(fontSize: 9)),
                  pw.Text(
                    'Rp ${p['Harga']}',
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                ],
              ),

              pw.SizedBox(height: 4),
              pw.Text('------------------------------'),

              // ===== TOTAL =====
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'TOTAL',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'Rp ${p['Harga']}',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),

              pw.Text('=============================='),
              pw.SizedBox(height: 6),

              // ===== FOOTER =====
              pw.Center(
                child: pw.Text(
                  'TERIMA KASIH',
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  'Barang yang sudah dibeli\nTidak dapat dikembalikan',
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 7),
                ),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (_) async => pdf.save());
  }

  Future<void> addOrUpdate({int? id}) async {
    if (isSaving || isUploading) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tunggu foto selesai diupload')),
      );
      return;
    }

    if (imageUrl == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Foto wajib ditambahkan')));
      return;
    }

    if (nameController.text.isEmpty ||
        priceController.text.isEmpty ||
        stokController.text.isEmpty ||
        kategoriController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Lengkapi semua field')));
      return;
    }

    setState(() => isSaving = true);

    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final data = {
        'NamaProduk': nameController.text,
        'Harga': int.parse(priceController.text),
        'Stok': int.parse(stokController.text),
        'Deskripsi': deskripsiController.text,
        'Kategori': kategoriController.text,
        'user_id': user.id,
        if (imageUrl != null) 'foto': imageUrl,
      };

      if (id == null) {
        final inserted = await supabase
            .from('Produk')
            .insert(data)
            .select()
            .single();
        allProducts.insert(0, inserted);
      } else {
        final updated = await supabase
            .from('Produk')
            .update(data)
            .eq('Produkid', id)
            .select()
            .single();

        final i = allProducts.indexWhere((e) => e['Produkid'] == id);
        if (i != -1) allProducts[i] = updated;
      }

      clearForm();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Berhasil disimpan')));
      }
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Future<void> deleteProduct(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Produk'),
        content: const Text('Yakin ingin menghapus produk ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await supabase.from('Produk').delete().eq('Produkid', id);

    setState(() => allProducts.removeWhere((e) => e['Produkid'] == id));

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Produk berhasil dihapus')));
  }

  void clearForm() {
    nameController.clear();
    priceController.clear();
    stokController.clear();
    deskripsiController.clear();
    kategoriController.clear();
    imageUrl = null;
  }

  void showForm({Map<String, dynamic>? product}) {
    if (product != null) {
      nameController.text = product['NamaProduk'];
      priceController.text = product['Harga'].toString();
      stokController.text = product['Stok'].toString();
      kategoriController.text = product['Kategori'];
      deskripsiController.text = product['Deskripsi'] ?? '';
      imageUrl = product['foto'];
    } else {
      clearForm();
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ===== TITLE =====
              Center(
                child: Text(
                  product == null ? 'Tambah Produk' : 'Edit Produk',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // ===== NAMA =====
              _input(
                controller: nameController,
                label: 'Nama Produk',
                icon: Icons.inventory_2_outlined,
              ),

              // ===== HARGA =====
              _input(
                controller: priceController,
                label: 'Harga',
                icon: Icons.payments_outlined,
                keyboard: TextInputType.number,
                formatters: [FilteringTextInputFormatter.digitsOnly],
              ),

              // ===== STOK =====
              _input(
                controller: stokController,
                label: 'Stok',
                icon: Icons.storage_outlined,
                keyboard: TextInputType.number,
                formatters: [FilteringTextInputFormatter.digitsOnly],
              ),

              // ===== KATEGORI =====
              GestureDetector(
                key: _kategoriKey,
                onTap: showKategoriPicker,
                child: AbsorbPointer(
                  child: _input(
                    controller: kategoriController,
                    label: 'Kategori',
                    icon: Icons.category_outlined,
                    hint: 'Pilih Kategori',
                  ),
                ),
              ),

              // ===== DESKRIPSI =====
              _input(
                controller: deskripsiController,
                label: 'Deskripsi',
                icon: Icons.notes_outlined,
                maxLines: 3,
              ),

              const SizedBox(height: 12),

              // ===== FOTO =====
              Row(
                children: [
                  if (imageUrl != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        imageUrl!,
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return const SizedBox(
                            width: 64,
                            height: 64,
                            child: Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return const SizedBox(
                            width: 64,
                            height: 64,
                            child: Icon(Icons.broken_image, size: 32),
                          );
                        },
                      ),
                    )
                  else
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.image_outlined),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: pickAndUploadImage,
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: const Text('Tambah Foto'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ===== ACTION =====
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: (isSaving || isUploading)
                          ? null
                          : () => addOrUpdate(id: product?['Produkid']),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),

                      child: isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Simpan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = filterProducts();

    return Scaffold(
      appBar: AppBar(title: const Text('Bengkel Mboissh')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showForm(),
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: bottomIndex,
        onTap: (i) {
          setState(() => bottomIndex = i);
          if (i == 1) showLogoutConfirm();
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.logout), label: 'Logout'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              controller: searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Cari produk / kategori...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.55,
              ),
              itemCount: data.length,
              itemBuilder: (_, i) {
                final p = data[i];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AspectRatio(
                          aspectRatio: 1,
                          child: p['foto'] == null
                              ? const Icon(Icons.image, size: 40)
                              : Image.network(
                                  p['foto'],
                                  fit: BoxFit.cover,
                                  cacheWidth: 600,
                                  gaplessPlayback: true,
                                  loadingBuilder:
                                      (context, child, loadingProgress) {
                                        if (loadingProgress == null)
                                          return child;
                                        return const Center(
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        );
                                      },
                                  errorBuilder: (context, error, stackTrace) {
                                    return const Icon(
                                      Icons.broken_image,
                                      size: 40,
                                    );
                                  },
                                ),
                        ),

                        const SizedBox(height: 6),
                        Text(
                          p['NamaProduk'],
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text('Kategori: ${p['Kategori']}'),
                        Text('Stok: ${p['Stok']}'),
                        Text(
                          'Rp ${p['Harga']}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          p['Deskripsi'] ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, size: 18),
                              onPressed: () => showForm(product: p),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, size: 18),
                              onPressed: () => deleteProduct(p['Produkid']),
                            ),
                            IconButton(
                              icon: const Icon(Icons.print, size: 18),
                              onPressed: () => printStrukPdf(p),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
