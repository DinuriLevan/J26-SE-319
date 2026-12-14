import 'package:flutter/material.dart';

import 'models/character_stroke_definition.dart';
import 'screens/character_demonstration_screen.dart';
import 'screens/english_handwriting_result_screen.dart';
import 'services/handwriting_classifier.dart';
import 'widgets/character_selection_view.dart';

// Sinhala letters currently offered by the handwriting practice flow.
const _sinhalaVowels = [
  'අ',
  'ආ',
  'ඇ',
  'ඈ',
  'ඉ',
  'ඊ',
  'උ',
  'ඌ',
  'එ',
  'ඒ',
  'ඔ',
  'ඕ',
];

const _sinhalaConsonants = [
  'ක',
  'ග',
  'ච',
  'ජ',
  'ට',
  'ඩ',
  'ණ',
  'ත',
  'ථ',
  'ද',
  'ධ',
  'න',
  'ප',
  'බ',
  'ම',
  'ය',
  'ර',
  'ල',
  'ව',
  'ශ',
  'ෂ',
  'ස',
  'හ',
  'ළ',
];

// Learning availability is independent of the classifier's output indices.
const sinhalaLearningCharacters = [..._sinhalaVowels, ..._sinhalaConsonants];

class SinhalaHandwritingScreen extends StatelessWidget {
  const SinhalaHandwritingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('සිංහල Handwriting'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
                child: Text('${sinhalaLearningCharacters.length} අකුරු')),
          ),
        ],
      ),
      body: SafeArea(
        child: CharacterSelectionView(
          sections: const [
            CharacterSectionData(
              title: 'ස්වර (Vowels)',
              characters: _sinhalaVowels,
            ),
            CharacterSectionData(
              title: 'ව්‍යංජන (Consonants)',
              characters: _sinhalaConsonants,
            ),
          ],
          onCharacterSelected: (character) =>
              _openDemonstration(context, character),
        ),
      ),
    );
  }

  Future<void> _openDemonstration(
      BuildContext context, String character) async {
    final action =
        await Navigator.of(context).push<EnglishHandwritingResultAction>(
      MaterialPageRoute<EnglishHandwritingResultAction>(
        builder: (_) => CharacterDemonstrationScreen(
          character: character,
          language: HandwritingLanguage.sinhala,
          modelType: HandwritingModelType.sinhala,
        ),
      ),
    );
    if (!context.mounted ||
        action != EnglishHandwritingResultAction.nextLetter) {
      return;
    }
    final next = sinhalaLearningCharacters.indexOf(character) + 1;
    if (next > 0 && next < sinhalaLearningCharacters.length) {
      await _openDemonstration(context, sinhalaLearningCharacters[next]);
    }
  }
}
