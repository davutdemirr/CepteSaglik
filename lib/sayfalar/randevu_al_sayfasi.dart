import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../servisler/kimlik_servisi.dart';
import '../servisler/veri_servisi.dart';

class RandevuAlSayfasi extends StatefulWidget {
  const RandevuAlSayfasi({super.key});

  @override
  State<RandevuAlSayfasi> createState() => _RandevuAlSayfasiState();
}

class _RandevuAlSayfasiState extends State<RandevuAlSayfasi> {
  final KimlikServisi _kimlikServisi = KimlikServisi();
  final VeriServisi _veriServisi = VeriServisi();
  final Color anaRenk = const Color(0xFF800020);
  
  List<Map<String, dynamic>> _doktorlar = [];
  bool _yukleniyor = true;
  String? _secilenDoktorUid;
  DateTime? _secilenTarih;
  String? _secilenSaat;
  final TextEditingController _notController = TextEditingController();

  final List<String> _saatler = [
    '09:00', '09:30', '10:00', '10:30', '11:00', '11:30',
    '13:00', '13:30', '14:00', '14:30', '15:00', '15:30',
    '16:00', '16:30', '17:00',
  ];

  @override
  void initState() {
    super.initState();
    _doktorlariYukle();
  }

  @override
  void dispose() {
    _notController.dispose();
    super.dispose();
  }

  Future<void> _doktorlariYukle() async {
    try {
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
    } catch (e) {
      if (mounted) {
        setState(() {
          _yukleniyor = false;
        });
      }
    }
  }

  Future<void> _randevuOlustur() async {
    if (_secilenDoktorUid == null || _secilenTarih == null || _secilenSaat == null) {
      _mesajGoster('Lütfen tüm alanları doldurun', hata: true);
      return;
    }

    final hastaUid = _kimlikServisi.mevcutKullanici?.uid;
    if (hastaUid == null) return;

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (c) => Center(child: CircularProgressIndicator(color: anaRenk)),
      );

      final doktor = _doktorlar.firstWhere((d) => d['uid'] == _secilenDoktorUid);
      final unvan = doktor['unvan'] ?? 'Dr.';
      final ad = doktor['ad'] ?? '';
      final soyad = doktor['soyad'] ?? '';

      await FirebaseFirestore.instance.collection('randevular').add({
        'hastaUid': hastaUid,
        'doktorUid': _secilenDoktorUid,
        'doktorAdi': '$unvan $ad $soyad',
        'tarih': Timestamp.fromDate(_secilenTarih!),
        'saat': _secilenSaat,
        'not': _notController.text.trim(),
        'durum': 'beklemede',
        'olusturulmaTarihi': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.pop(context); // Dialog
        Navigator.pop(context); // Sayfa
        _mesajGoster('✅ Randevu başarıyla oluşturuldu!');
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        _mesajGoster('Hata: ${e.toString()}', hata: true);
      }
    }
  }

  void _mesajGoster(String mesaj, {bool hata = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mesaj),
        backgroundColor: hata ? Colors.red[700] : Colors.green[700],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Randevu Al"),
      ),
      body: _yukleniyor
          ? Center(child: CircularProgressIndicator(color: anaRenk))
          : _doktorlar.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.medical_services_outlined, size: 80, color: Colors.grey[300]),
                        const SizedBox(height: 16),
                        const Text(
                          'Henüz doktorunuz yok',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Randevu alabilmek için önce bir doktora talep göndermelisiniz',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Doktor Seçin",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _secilenDoktorUid,
                        decoration: InputDecoration(
                          prefixIcon: Icon(Icons.person, color: anaRenk),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: anaRenk, width: 2),
                          ),
                        ),
                        hint: const Text('Doktor seçin'),
                        items: _doktorlar.map<DropdownMenuItem<String>>((doktor) {
                          final unvan = doktor['unvan'] ?? 'Dr.';
                          final ad = doktor['ad'] ?? '';
                          final soyad = doktor['soyad'] ?? '';
                          final uzmanlik = doktor['uzmanlik'] ?? '';
                          
                          return DropdownMenuItem<String>(
                            value: doktor['uid'],
                            child: Text(
                              uzmanlik.isNotEmpty 
                                  ? '$unvan $ad $soyad - $uzmanlik'
                                  : '$unvan $ad $soyad',
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _secilenDoktorUid = value;
                          });
                        },
                      ),
                      const SizedBox(height: 24),
                      
                      const Text(
                        "Tarih Seçin",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () async {
                          final tarih = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now().add(const Duration(days: 1)),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(const Duration(days: 90)),
                            builder: (context, child) {
                              return Theme(
                                data: Theme.of(context).copyWith(
                                  colorScheme: ColorScheme.light(primary: anaRenk),
                                ),
                                child: child!,
                              );
                            },
                          );
                          if (tarih != null) {
                            setState(() {
                              _secilenTarih = tarih;
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey[300]!),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.calendar_today, color: anaRenk),
                              const SizedBox(width: 12),
                              Text(
                                _secilenTarih != null
                                    ? '${_secilenTarih!.day}/${_secilenTarih!.month}/${_secilenTarih!.year}'
                                    : 'Tarih seçin',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: _secilenTarih != null 
                                      ? Theme.of(context).textTheme.bodyLarge?.color 
                                      : Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      
                      const Text(
                        "Saat Seçin",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _saatler.map((saat) {
                          final secili = _secilenSaat == saat;
                          return InkWell(
                            onTap: () {
                              setState(() {
                                _secilenSaat = saat;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: secili ? anaRenk : Colors.white,
                                border: Border.all(
                                  color: secili ? anaRenk : Colors.grey[300]!,
                                  width: secili ? 2 : 1,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                saat,
                                style: TextStyle(
                                  color: secili ? Colors.white : Colors.black87,
                                  fontWeight: secili ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 24),
                      
                      const Text(
                        "Not (Opsiyonel)",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _notController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: 'Randevu ile ilgili notunuz...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: anaRenk, width: 2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: _randevuOlustur,
                          icon: const Icon(Icons.check, color: Colors.white),
                          label: const Text(
                            "Randevu Oluştur",
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: anaRenk,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
