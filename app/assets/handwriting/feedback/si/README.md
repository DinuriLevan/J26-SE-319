# Sinhala handwriting feedback recordings

Place a native Sinhala speaker's recording of each phrase in this folder using the exact filenames below. The app checks for an installed Sinhala voice first, then looks for the corresponding bundled recording. Rebuild after adding recordings. This folder currently contains no recordings.

| Feedback | English | Sinhala | Recording |
|---|---|---|---|
| success | Great job! | හරිම හොඳයි! | `great_job.mp3` |
| retry | Let’s try again! | අපි ආයෙත් උත්සාහ කරමු! | `try_again.mp3` |
| lines | Let’s try again. Write along the lines. | ආයෙත් උත්සාහ කරමු. රේඛා අනුව අකුර ලියමු. | `follow_lines.mp3` |
| bigger | Write a little bigger. | අකුර ටිකක් ලොකුවට ලියමු. | `write_bigger.mp3` |
| smaller | Write a little smaller. | අකුර ටිකක් පොඩියට ලියමු. | `write_smaller.mp3` |
| lower | Write a little lower. | අකුර ටිකක් පහළින් ලියමු. | `write_lower.mp3` |
| higher | Write a little higher. | අකුර ටිකක් ඉහළින් ලියමු. | `write_higher.mp3` |
| baseline | Let your letter sit on the line. | අකුර රේඛාව මත ලියමු. | `baseline.mp3` |
| upper | Extend your letter a little higher. | අකුරේ ඉහළ කොටස ටිකක් දිගට ලියමු. | `upper_extension.mp3` |
| tail | Extend your letter below the line. | අකුරේ පහළ කොටස රේඛාවෙන් පහළට ලියමු. | `lower_extension.mp3` |
| blank | Let’s write the letter first. | මුලින්ම අකුර ලියමු. | `blank_canvas.mp3` |
| dot | Leave space above the letter for the dot. | අකුරට ඉහළින් තිත තියමු. | `dot.mp3` |

The baseline phrase is reserved for an explicit baseline result. The existing validator reports vertical positioning and has no separate baseline failure.

To check an Android device, open **Text-to-speech output** in Settings, open the preferred engine's settings, select **Install voice data**, and download **Sinhala (Sri Lanka)** if offered. Menu names vary by device. Return to AkuRin and submit a Sinhala attempt. If the engine offers no Sinhala download, bundle the recordings in this table instead and rebuild the app. Recognition and visual feedback work while audio is unavailable.
