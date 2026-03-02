import 'package:flutter/material.dart';
import '../utils/validators.dart';

/// Şifre gücü göstergesi widget'ı
class SifreGucuGostergesi extends StatelessWidget {
  final String password;

  const SifreGucuGostergesi({
    super.key,
    required this.password,
  });

  @override
  Widget build(BuildContext context) {
    final strength = Validators.calculatePasswordStrength(password);

    if (password.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        
        // Güç çubuğu
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: strength.score / 5,
                  minHeight: 8,
                  backgroundColor: Colors.grey[300],
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _getStrengthColor(strength.score),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              strength.level,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: _getStrengthColor(strength.score),
              ),
            ),
          ],
        ),
        
        // Gereksinimler listesi
        if (strength.feedback.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: strength.feedback.map((req) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.orange[200]!),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.info_outline, size: 12, color: Colors.orange[700]),
                    const SizedBox(width: 4),
                    Text(
                      req,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.orange[700],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
        
        // Başarılı mesajı
        if (strength.isValid) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.check_circle, size: 16, color: Colors.green[700]),
              const SizedBox(width: 6),
              Text(
                'Şifre gereksinimleri karşılandı',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.green[700],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Color _getStrengthColor(int score) {
    if (score <= 2) return Colors.red;
    if (score == 3) return Colors.orange;
    if (score == 4) return Colors.lightGreen;
    return Colors.green;
  }
}
