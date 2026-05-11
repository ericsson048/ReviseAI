// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:reviseai_live/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─────────────────────────────────────────────
//  CONSTANTS
// ─────────────────────────────────────────────
const Color _kSkyTop = Color(0xFF0D47A1);
const Color _kSkyBottom = Color(0xFF42A5F5);
const Color _kTeal = Color(0xFF0D9488);
const Color _kOrange = Color(0xFFFF6B35);
const Color _kGold = Color(0xFFFFD700);

const String kSelectedCharacterIdKey = 'snowboard_selected_character_id';

// ─────────────────────────────────────────────
//  MODEL
// ─────────────────────────────────────────────
class SnowboardCharacterModel {
  final int id;
  final String key;
  final String name;
  final String emoji;
  final int xpThreshold;
  final bool isDefault;
  final bool isUnlocked;

  const SnowboardCharacterModel({
    required this.id,
    required this.key,
    required this.name,
    required this.emoji,
    required this.xpThreshold,
    required this.isDefault,
    required this.isUnlocked,
  });

  factory SnowboardCharacterModel.fromJson(Map<String, dynamic> json) {
    return SnowboardCharacterModel(
      id: _parseInt(json['id']),
      key: (json['key'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      emoji: (json['emoji'] ?? '🏂').toString(),
      xpThreshold: _parseInt(json['xp_threshold']),
      isDefault: json['is_default'] == true,
      isUnlocked: json['is_unlocked'] == true,
    );
  }

  static int _parseInt(Object? value) {
    if (value is int) return value;
    return int.tryParse((value ?? '0').toString()) ?? 0;
  }
}

// ─────────────────────────────────────────────
//  CHARACTER SELECT SCREEN
// ─────────────────────────────────────────────
class CharacterSelectScreen extends StatefulWidget {
  /// Optional callback invoked after a character is successfully selected.
  final VoidCallback? onCharacterSelected;

  const CharacterSelectScreen({
    Key? key,
    this.onCharacterSelected,
  }) : super(key: key);

  @override
  State<CharacterSelectScreen> createState() => _CharacterSelectScreenState();
}

class _CharacterSelectScreenState extends State<CharacterSelectScreen> {
  List<SnowboardCharacterModel> _characters = [];
  bool _isLoading = true;
  String? _error;
  int? _selectedCharacterId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    // Load persisted selection and characters in parallel
    final results = await Future.wait([
      _loadSelectedId(),
      _fetchCharacters(),
    ]);
    if (!mounted) return;
    setState(() {
      _selectedCharacterId = results[0] as int?;
      final chars = results[1] as List<SnowboardCharacterModel>?;
      if (chars != null) {
        _characters = chars;
      }
      _isLoading = false;
    });
  }

  Future<int?> _loadSelectedId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(kSelectedCharacterIdKey);
  }

  Future<List<SnowboardCharacterModel>?> _fetchCharacters() async {
    try {
      final response = await ApiService.instance
          .getRequest('/quizzes/snowboard-characters/');
      // The API may return a list wrapped in 'results' or directly as a list
      final raw = response['results'] ?? response;
      if (raw is List) {
        return raw
            .whereType<Map<String, dynamic>>()
            .map(SnowboardCharacterModel.fromJson)
            .toList();
      }
      return [];
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
      return null;
    }
  }

  Future<void> _selectCharacter(SnowboardCharacterModel character) async {
    if (!character.isUnlocked) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(kSelectedCharacterIdKey, character.id);

    if (!mounted) return;
    setState(() => _selectedCharacterId = character.id);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(character.emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Text(
              'Personnage sélectionné !',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        backgroundColor: _kTeal,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );

    widget.onCharacterSelected?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_kSkyTop, _kSkyBottom, Color(0xFFF0F8FF)],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ── AppBar ──────────────────────────────────
              _buildAppBar(context),
              // ── Body ────────────────────────────────────
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const Expanded(
            child: Text(
              'Choisir un personnage',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          // Spacer to balance the back button
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 16),
            Text(
              'Chargement des personnages...',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('❌', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              const Text(
                'Impossible de charger les personnages.',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(color: Colors.white60, fontSize: 12),
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                    _error = null;
                  });
                  _loadData();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kOrange,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_characters.isEmpty) {
      return const Center(
        child: Text(
          'Aucun personnage disponible.',
          style: TextStyle(color: Colors.white70, fontSize: 15),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.78,
      ),
      itemCount: _characters.length,
      itemBuilder: (context, index) {
        final character = _characters[index];
        return _CharacterCard(
          character: character,
          isSelected: _selectedCharacterId == character.id,
          onTap: () => _selectCharacter(character),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
//  CHARACTER CARD
// ─────────────────────────────────────────────
class _CharacterCard extends StatelessWidget {
  final SnowboardCharacterModel character;
  final bool isSelected;
  final VoidCallback onTap;

  const _CharacterCard({
    required this.character,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isLocked = !character.isUnlocked;

    return GestureDetector(
      onTap: isLocked ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isLocked
                ? [
                    Colors.blueGrey.shade800.withOpacity(0.6),
                    Colors.blueGrey.shade900.withOpacity(0.6),
                  ]
                : isSelected
                    ? [
                        const Color(0xFF0D9488).withOpacity(0.85),
                        const Color(0xFF0D47A1).withOpacity(0.85),
                      ]
                    : [
                        Colors.white.withOpacity(0.18),
                        Colors.white.withOpacity(0.08),
                      ],
          ),
          border: Border.all(
            color: isSelected
                ? _kGold
                : isLocked
                    ? Colors.white12
                    : _kTeal.withOpacity(0.7),
            width: isSelected ? 2.5 : 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: _kGold.withOpacity(0.4),
                    blurRadius: 14,
                    spreadRadius: 2,
                  ),
                  BoxShadow(
                    color: _kTeal.withOpacity(0.3),
                    blurRadius: 20,
                    spreadRadius: 4,
                  ),
                ]
              : isLocked
                  ? []
                  : [
                      BoxShadow(
                        color: _kTeal.withOpacity(0.2),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
            child: Stack(
              children: [
                // ── Card content ──────────────────────────
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Emoji
                      Opacity(
                        opacity: isLocked ? 0.35 : 1.0,
                        child: Text(
                          character.emoji,
                          style: const TextStyle(fontSize: 36),
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Name
                      Text(
                        character.name,
                        style: TextStyle(
                          color: isLocked
                              ? Colors.white38
                              : Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.3,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      // XP threshold for locked characters
                      if (isLocked) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.amber.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: Colors.amber.withOpacity(0.4)),
                          ),
                          child: Text(
                            '${character.xpThreshold} XP',
                            style: const TextStyle(
                              color: Colors.amber,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // ── Lock overlay ──────────────────────────
                if (isLocked)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: Colors.black.withOpacity(0.35),
                      ),
                      child: const Center(
                        child: Text('🔒', style: TextStyle(fontSize: 22)),
                      ),
                    ),
                  ),

                // ── Selected checkmark ────────────────────
                if (isSelected)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: _kGold,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: _kGold.withOpacity(0.5),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
