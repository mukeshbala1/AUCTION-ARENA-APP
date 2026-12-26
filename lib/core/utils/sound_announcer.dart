import 'package:flutter_tts/flutter_tts.dart';
import 'formatters.dart';
import '../../models/player.dart';

class SoundAnnouncer {
  static final SoundAnnouncer _instance = SoundAnnouncer._internal();
  factory SoundAnnouncer() => _instance;
  SoundAnnouncer._internal();

  final FlutterTts _tts = FlutterTts();
  bool isMuted = false;
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;
    try {
      await _tts.setLanguage("en-US");
      await _tts.setPitch(1.2);
      await _tts.setSpeechRate(0.52);
      _isInitialized = true;
    } catch (_) {}
  }

  void toggleMute() {
    isMuted = !isMuted;
    if (isMuted) {
      stop();
    }
  }

  Future<void> speak(String text, {bool interrupt = false}) async {
    if (isMuted) return;
    await init();
    try {
      if (interrupt) {
        await _tts.stop();
      }
      await _tts.speak(text);
    } catch (_) {}
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  void announcePlayer(Player player, int lotNumber, int totalLots) {
    final base = Formatters.formatCurrency(player.basePriceLakhs)
        .replaceAll('₹', '')
        .replaceAll('Cr', 'Crore')
        .replaceAll('L', 'Lakhs');
    final role = Formatters.getRoleLabel(player.role);
    speak(
      "Lot number $lotNumber: ${player.name}, $role from ${player.country}. Base price $base.",
      interrupt: true,
    );
  }

  void announceBid(String teamName, int amountLakhs) {
    final amt = Formatters.formatCurrency(amountLakhs)
        .replaceAll('₹', '')
        .replaceAll('Cr', 'Crore')
        .replaceAll('L', 'Lakhs');
    speak("$teamName bids $amt.", interrupt: true);
  }

  void announceMyBid(int amountLakhs) {
    final amt = Formatters.formatCurrency(amountLakhs)
        .replaceAll('₹', '')
        .replaceAll('Cr', 'Crore')
        .replaceAll('L', 'Lakhs');
    speak("Your bid of $amt placed.", interrupt: true);
  }

  void announceSold(String playerName, String teamName, int priceLakhs) {
    final amt = Formatters.formatCurrency(priceLakhs)
        .replaceAll('₹', '')
        .replaceAll('Cr', 'Crore')
        .replaceAll('L', 'Lakhs');
    speak("Sold! $playerName sold to $teamName for $amt!", interrupt: true);
  }

  void announceUnsold(String playerName) {
    speak("$playerName goes unsold.", interrupt: true);
  }

  void announceSkip() {
    speak("Skipped.", interrupt: true);
  }

  void announcePhase(String phase) {
    if (phase == 'unsold_round') {
      speak("Unsold players round starts now!", interrupt: true);
    } else if (phase == 'finished') {
      speak("The auction has concluded! Squad analysis ready.", interrupt: true);
    }
  }
}
