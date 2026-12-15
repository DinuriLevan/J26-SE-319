# Sinhala handwriting feedback recordings

This folder contains offline Sinhala feedback clips generated with eSpeak NG 1.52.0 using the Sinhala voice at 140 words per minute. The app plays the matching bundled WAV first and uses system speech if the clip is unavailable. A native speaker can replace the synthetic clips with recordings of the same phrases using the filenames below.

| Feedback | English | Sinhala | Recording |
|---|---|---|---|
| success | Great job! | හරිම හොඳයි! | `great_job.wav` |
| retry | Let’s try again! | අපි ආයෙත් උත්සාහ කරමු! | `try_again.wav` |
| lines | Let’s try again. Write along the lines. | ආයෙත් උත්සාහ කරමු. රේඛා අනුව අකුර ලියමු. | `follow_lines.wav` |
| bigger | Write a little bigger. | අකුර ටිකක් ලොකුවට ලියමු. | `write_bigger.wav` |
| smaller | Write a little smaller. | අකුර ටිකක් පොඩියට ලියමු. | `write_smaller.wav` |
| lower | Write a little lower. | අකුර ටිකක් පහළින් ලියමු. | `write_lower.wav` |
| higher | Write a little higher. | අකුර ටිකක් ඉහළින් ලියමු. | `write_higher.wav` |
| baseline | Let your letter sit on the line. | අකුර රේඛාව මත ලියමු. | `baseline.wav` |
| upper | Extend your letter a little higher. | අකුරේ ඉහළ කොටස ටිකක් දිගට ලියමු. | `upper_extension.wav` |
| tail | Extend your letter below the line. | අකුරේ පහළ කොටස රේඛාවෙන් පහළට ලියමු. | `lower_extension.wav` |
| blank | Let’s write the letter first. | මුලින්ම අකුර ලියමු. | `blank_canvas.wav` |
| dot | Leave space above the letter for the dot. | අකුරට ඉහළින් තිත තියමු. | `dot.wav` |

The baseline phrase is reserved for an explicit baseline result. The existing validator reports vertical positioning and has no separate baseline failure.

The stroke feedback clips use the same voice and format.

| Feedback | Sinhala | Recording |
|---|---|---|
| Stroke count | නිවැරදි ඉරි ගණන යොදා අකුර ලියමු. | `stroke_count.wav` |
| Stroke order | නිවැරදි පිළිවෙළට අකුර ලියමු. | `stroke_order.wav` |
| Missing stroke | අකුර සම්පූර්ණ කරමු. | `missing_stroke.wav` |
| Extra stroke | අමතර ඉරි නැතුව අකුර ලියමු. | `extra_stroke.wav` |

To check an Android device, open **Text-to-speech output** in Settings, open the preferred engine's settings, select **Install voice data**, and download **Sinhala (Sri Lanka)** if offered. Menu names vary by device. Return to AkuRin and submit a Sinhala attempt. If the engine offers no Sinhala download, the app plays the bundled clips. The fallback requires a build that includes these assets.
