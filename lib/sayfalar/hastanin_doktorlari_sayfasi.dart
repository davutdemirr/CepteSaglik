import 'package:flutter/material.dart';
import '../servisler/veri_servisi.dart';
import '../servisler/kimlik_servisi.dart';
import 'doktor_detay_sayfasi.dart';

class HastaninDoktorlariSayfasi extends StatefulWidget {
  const HastaninDoktorlariSayfasi({super.key});

  @override
  State<HastaninDoktorlariSayfasi> createState() => _HastaninDoktorlariSayfasiState();
}

class _HastaninDoktorlariSayfasiState extends State<HastaninDoktorlariSayfasi> {
  final VeriServisi _veriServisi = VeriServisi();
  final KimlikServisi _kimlikServisi = KimlikServisi();
  final Color anaRenk = const Color(0xFF800020);
  
  List<Map<String, dynamic>> _doktorlar = [];
  bool _yukleniyor = true;

  @override
  void initState() {
    super.initState();
    _doktorlariYukle();
  }

  Future<void> _doktorlariYukle() async {
    final hastaUid = _kimlikServisi.mevcutKullanici?.uid;
    if (hastaUid != null) {
      final doktorlar = await _veriServisi.hastaniDoktorlariniGetir(hastaUid);
      if (mounted) {
        setState(() {
          _doktorlar = doktorlar;
          _yukleniyor = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Doktorlarım'),
        elevation: 0,
      ),
      body: _yukleniyor
          ? Center(child: CircularProgressIndicator(color: anaRenk))
          : _doktorlar.isEmpty
              ? _bosListeGoster()
              : RefreshIndicator(
                  color: anaRenk,
                  onRefresh: _doktorlariYukle,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _doktorlar.length,
                    itemBuilder: (context, index) {
                      return _doktorKarti(_doktorlar[index]);
                    },
                  ),
                ),
    );
  }

  Widget _doktorKarti(Map<String, dynamic> doktor) {
    final ad = doktor['ad'] ?? 'İsimsiz';
    final soyad = doktor['soyad'] ?? '';
    final uzmanlikAlanlari = doktor['uzmanlikAlanlari'] as List<dynamic>?;
    final telefon = doktor['telefon'] ?? '';
    final doktorUid = doktor['uid'] ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          if (doktorUid.isNotEmpty) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (c) => DoktorDetaySayfasi(doktorUid: doktorUid),
              ),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // Avatar
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [anaRenk, anaRenk.withOpacity(0.7)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        ad.isNotEmpty ? ad[0].toUpperCase() : 'D',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  
                  // Bilgiler
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Dr. $ad $soyad',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (uzmanlikAlanlari != null && uzmanlikAlanlari.isNotEmpty)
                          Text(
                            uzmanlikAlanlari.join(', '),
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  
                  // Ok İkonu
                  Icon(Icons.arrow_forward_ios, size: 16, color: anaRenk),
                ],
              ),
              
              if (telefon.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.phone, size: 18, color: anaRenk),
                    const SizedBox(width: 8),
                    Text(
                      telefon,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[700],
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _bosListeGoster() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.medical_services_outlined,
              size: 80,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              'Henüz doktorunuz bulunmuyor',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Doktor bul sayfasından doktorlara talep gönderebilirsiniz',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
              },
              icon: const Icon(Icons.search),
              label: const Text('Doktor Bul'),
              style: ElevatedButton.styleFrom(
                backgroundColor: anaRenk,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
