import 'package:flutter/material.dart';
import '../servisler/veri_servisi.dart';

class HastaVeriGirisSayfasi extends StatefulWidget {
  final String veriTuru; // "Tansiyon" veya "Şeker"
  const HastaVeriGirisSayfasi({super.key, required this.veriTuru});

  @override
  State<HastaVeriGirisSayfasi> createState() => _HastaVeriGirisSayfasiState();
}

class _HastaVeriGirisSayfasiState extends State<HastaVeriGirisSayfasi> {
  double _deger1 = 120; // Büyük Tansiyon veya Şeker
  double _deger2 = 80;  // Küçük Tansiyon (Sadece tansiyonda kullanılır)
  
  final Color anaRenk = const Color(0xFF800020);
  final VeriServisi _veriServisi = VeriServisi();
  bool _kaydediliyor = false;

  @override
  Widget build(BuildContext context) {
    bool tansiyonMu = widget.veriTuru == "Tansiyon";

    return Scaffold(
      appBar: AppBar(title: Text("${widget.veriTuru} Ekle")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("Bugünkü Ölçümünüz", style: TextStyle(fontSize: 18, color: Colors.grey)),
            const SizedBox(height: 30),

            // BÜYÜK GÖSTERGE DAİRESİ
            Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: anaRenk, width: 8),
                color: Colors.white,
                boxShadow: [BoxShadow(color: anaRenk.withOpacity(0.2), blurRadius: 20, spreadRadius: 5)],
              ),
              child: Center(
                child: Text(
                  tansiyonMu 
                    ? "${_deger1.toInt()} / ${_deger2.toInt()}" 
                    : "${_deger1.toInt()}",
                  style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: anaRenk),
                ),
              ),
            ),
            
            const SizedBox(height: 40),

            // SLIDER KONTROLLERİ
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Column(
                children: [
                  Text(tansiyonMu ? "Büyük Tansiyon" : "Değer (mg/dL)", style: const TextStyle(fontWeight: FontWeight.bold)),
                  Slider(
                    value: _deger1,
                    min: tansiyonMu ? 80 : 50,
                    max: tansiyonMu ? 200 : 300,
                    activeColor: anaRenk,
                    onChanged: (v) => setState(() => _deger1 = v),
                  ),
                  
                  if (tansiyonMu) ...[
                    const SizedBox(height: 20),
                    const Text("Küçük Tansiyon", style: TextStyle(fontWeight: FontWeight.bold)),
                    Slider(
                      value: _deger2,
                      min: 40,
                      max: 130,
                      activeColor: anaRenk,
                      onChanged: (v) => setState(() => _deger2 = v),
                    ),
                  ]
                ],
              ),
            ),

            const Spacer(),

            // KAYDET BUTONU
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _kaydediliyor ? null : _olcumuKaydet,
                  child: _kaydediliyor
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text("Ölçümü Kaydet", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _olcumuKaydet() async {
    setState(() => _kaydediliyor = true);
    
    try {
      if (widget.veriTuru == "Tansiyon") {
        await _veriServisi.tansiyonKaydet(
          buyukTansiyon: _deger1.toInt(),
          kucukTansiyon: _deger2.toInt(),
        );
      } else {
        await _veriServisi.sekerKaydet(
          deger: _deger1.toInt(),
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Ölçüm başarıyla kaydedildi!")),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _kaydediliyor = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Hata: ${e.toString()}")),
        );
      }
    }
  }
}