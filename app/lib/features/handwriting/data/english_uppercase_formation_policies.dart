import '../models/formation_validation_policy.dart';

const _symmetric = FormationValidationPolicy(
  orientationPolicy: OrientationValidationPolicy.symmetricOrAmbiguous,
);

const _mirrorSensitive = FormationValidationPolicy(
  orientationPolicy: OrientationValidationPolicy.referenceMirror,
);

/// Explicit policy for every supported English uppercase character.
///
/// A/H/I/M/O/T/U/V/W/X/Y are horizontally symmetric (or too close to
/// symmetric for a reliable child-facing rejection). X still requires
/// crossing diagonals. Q and S use their own structural orientation checks.
const englishUppercaseFormationPolicies = <String, FormationValidationPolicy>{
  'A': _symmetric,
  'B': _mirrorSensitive,
  'C': _mirrorSensitive,
  'D': FormationValidationPolicy(
    orientationPolicy: OrientationValidationPolicy.referenceMirror,
    useStrokeCorrespondenceForOrientation: true,
  ),
  'E': _mirrorSensitive,
  'F': _mirrorSensitive,
  'G': _mirrorSensitive,
  'H': _symmetric,
  'I': _symmetric,
  'J': _mirrorSensitive,
  'K': _mirrorSensitive,
  'L': _mirrorSensitive,
  'M': _symmetric,
  'N': _mirrorSensitive,
  'O': _symmetric,
  'P': _mirrorSensitive,
  'Q': FormationValidationPolicy(
    orientationPolicy: OrientationValidationPolicy.referenceMirror,
    enforceShape: true,
    useStrokeCorrespondenceForOrientation: true,
  ),
  'R': _mirrorSensitive,
  'S': FormationValidationPolicy(
    orientationPolicy: OrientationValidationPolicy.referenceMirror,
    enforceShape: true,
  ),
  'T': _symmetric,
  'U': _symmetric,
  'V': FormationValidationPolicy(
    orientationPolicy: OrientationValidationPolicy.symmetricOrAmbiguous,
    enforceShape: true,
  ),
  'W': _symmetric,
  'X': FormationValidationPolicy(
    orientationPolicy: OrientationValidationPolicy.symmetricOrAmbiguous,
    enforceShape: true,
  ),
  'Y': _symmetric,
  'Z': FormationValidationPolicy(
    orientationPolicy: OrientationValidationPolicy.referenceMirror,
    enforceShape: true,
    useStrokeCorrespondenceForOrientation: true,
  ),
};
