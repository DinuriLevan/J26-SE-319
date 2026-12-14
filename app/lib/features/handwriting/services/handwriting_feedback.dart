import '../models/character_stroke_definition.dart';
import 'handwriting_guideline_validator.dart';

enum HandwritingFeedback {
  success('Great job!', 'හරිම හොඳයි!', 'great_job'),
  retry('Let’s try again!', 'අපි ආයෙත් උත්සාහ කරමු!', 'try_again'),
  lines('Let’s try again. Write along the lines.',
      'ආයෙත් උත්සාහ කරමු. රේඛා අනුව අකුර ලියමු.', 'follow_lines'),
  bigger('Write a little bigger.', 'අකුර ටිකක් ලොකුවට ලියමු.', 'write_bigger'),
  smaller(
      'Write a little smaller.', 'අකුර ටිකක් පොඩියට ලියමු.', 'write_smaller'),
  lower('Write a little lower.', 'අකුර ටිකක් පහළින් ලියමු.', 'write_lower'),
  higher('Write a little higher.', 'අකුර ටිකක් ඉහළින් ලියමු.', 'write_higher'),
  baseline(
      'Let your letter sit on the line.', 'අකුර රේඛාව මත ලියමු.', 'baseline'),
  upper('Extend your letter a little higher.',
      'අකුරේ ඉහළ කොටස ටිකක් දිගට ලියමු.', 'upper_extension'),
  tail('Extend your letter below the line.',
      'අකුරේ පහළ කොටස රේඛාවෙන් පහළට ලියමු.', 'lower_extension'),
  blank('Let’s write the letter first.', 'මුලින්ම අකුර ලියමු.', 'blank_canvas'),
  dot('Leave space above the letter for the dot.', 'අකුරට ඉහළින් තිත තියමු.',
      'dot');

  const HandwritingFeedback(this.english, this.sinhala, this.recording);
  final String english;
  final String sinhala;
  final String recording;

  String text(HandwritingLanguage language) =>
      language == HandwritingLanguage.sinhala ? sinhala : english;

  String get sinhalaAsset => 'assets/handwriting/feedback/si/$recording.mp3';

  static HandwritingFeedback fromIssue(GuidelineIssue issue) => switch (issue) {
        GuidelineIssue.lines => lines,
        GuidelineIssue.bigger => bigger,
        GuidelineIssue.smaller => smaller,
        GuidelineIssue.lower => lower,
        GuidelineIssue.higher => higher,
        GuidelineIssue.upper => upper,
        GuidelineIssue.tail => tail,
        GuidelineIssue.dot => dot,
      };
}
