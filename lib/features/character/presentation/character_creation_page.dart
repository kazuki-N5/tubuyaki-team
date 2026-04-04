import 'package:flutter/material.dart';
import 'package:tubuyaki/core/presentation/widgets/animated_background.dart';
import 'package:tubuyaki/features/character/presentation/character_form_page.dart';

class CharacterCreationPage extends StatelessWidget {
  const CharacterCreationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('自分だけのパートナーを作る'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.brown[800],
      ),
      body: AnimatedBackground(
        child: Column(
          children: [
            // Top half: Manual selection/setup
            Expanded(
              child: _ChoiceCard(
                title: '画像を指定する',
                subtitle: '自分でお気に入りの画像を持っていたら',
                icon: Icons.image_search,
                color: Colors.white.withOpacity(0.6),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const CharacterFormPage(),
                    ),
                  );
                },
              ),
            ),
            // Divider with a little sparkle
            Container(
              height: 1,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    Colors.orange.withOpacity(0.3),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            // Bottom half: AI generation/setup
            Expanded(
              child: _ChoiceCard(
                title: '画像を生成する',
                subtitle: 'AIに理想の姿を描いてもらいたいなら',
                icon: Icons.image_search,
                color: Colors.orange.withOpacity(0.1),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const CharacterFormPage(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ChoiceCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.orange.withOpacity(0.2),
        highlightColor: Colors.orange.withOpacity(0.1),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 80, color: Colors.orange[800]),
              const SizedBox(height: 24),
              Text(
                title,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.brown[900],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.brown[600]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
