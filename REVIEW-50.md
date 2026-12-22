# Signal Run | 50 levels ka review

Godot mein F5 ya [Play-All-Levels.cmd](Play-All-Levels.cmd) se review map khulta hai. Saare missions available hain. Hara tick sirf review mein jeeti hui fight par lagta hai. Credits, shop, stars, replay count aur story review-50.cfg mein rehte hain. [Play-Story.cmd](Play-Story.cmd) se apni regular campaign kholein. F5 ko regular mode par wapas laane ke liye build/review-all.enabled ka naam review-all.disabled kar dein. Standard exports mein story mode rahega. Review presets alag hain.

## Platform builds

- [Windows Review](build/review-platforms/SignalRun-Review.exe) mein seedha campaign map khulta hai.
- [Android Review APK](build/review-platforms/SignalRun-Review.apk) debug build hai. App ID com.signalrun.canyon.review hai. Android emulator mein host GPU par [Level 9](build/review-platforms/phone-play2.png) aur [support menu](build/review-platforms/android-support.png) check huay. SwiftShader software renderer mein shader limit ki wajah se blank screen mili. Physical phone par performance abhi verify nahi hui.
- [Local web preview](Play-Web-Review.cmd) Python se sirf isi PC par game serve karta hai. Window band karne se server ruk jata hai. [Web ZIP](build/review-platforms/SignalRun-Review-Web.zip) mein index.html aur companion files hain. Browser mein touch se [Level 8](build/review-platforms/web-battle.png) khula.
- Godot ke Review Windows, Review Web aur Review Android presets mein campaign_review feature enabled hai. APK ko debug mode mein export karein. Recorded results neeche pichle balance run ke hain. Platform checks mein dobara 50 levels nahi chalaye.
- Naye specialists ki running ke liye squad ke chhe painted leg poses reuse huay hain. Unlock card, loss indicator, inactive support buttons aur elite attack effects bhi update huay hain.

## Naye routes

- [06 Neon Quay](build/elite-final-before/stage6.png) mein shehar, neeli lights aur thandi dark road hai.
- [07 Falcon Dunes](build/elite-final-before/stage7.png) mein registan, falcon ke mujassame aur rait hai.
- [08 Maple Keep](build/elite-final-before/stage8.png) mein pahari qila, maple aur lanterns hain.
- [09 Blue Docks](build/elite-final-before/stage9.png) mein din ki roshni, cranes aur ships hain. Level 4 ka rainy Harbor Siege bhi maujood hai.

[Artwork aur final prompts](scenery/ARTWORK.md) built-in image_gen se banay. Campaign mein kul 9 environments hain. Pehle paanch schedules ke mutabiq 11, 12, 12, 13 aur 13 waves chalti hain. Boss aakhri wave aur warning ke baad hi aata hai.

## 18 characters

[Allies](build/elite-final-before/guide.png) aur [Escorts](build/elite-final-before/foes.png) Field Guide mein hain. Combat mein pehli baar naya saathi recruit karne par milega. Dushman boss ke saath aayega. Level 4 par Arc aur Marshal guest hain. Har level ka pehla mix retry par barqarar rehta hai. Jeetne par agli baar mix dobara select hota hai. Purane character phir aa sakte hain. Pehle se maujood chapter bosses aur Breacher, Hacker, Torch aur Aegis barqarar hain.

| Level | Saathi | Level | Boss escort |
|---|---|---|---|
| 6 | Beacon | 5 | Marshal |
| 9 | Arc Trooper | 8 | Tracker |
| 14 | Rampart | 13 | Welder |
| 16 | Lancer | 17 | Bull |
| 22 | Hornet | 24 | Reaper |
| 28 | Salvo | 26 | Mortar |
| 32 | Tempest | 34 | Phantom |
| 38 | Mirage | 42 | Anchor |
| 45 | Orbit | 47 | Swarm |

## Local Godot check

Built-in pilot ne baghair shop upgrades ke 50 stages khele. Yeh automatic run tha. Aakhri adjustment mein special escorts ko boss ki attack series ke baad alag warning mili. Us change ke baad 8, 24, 47 aur 50 phir check huay. Neeche un chaar rows mein nayi timing hai. Baqi rows pehle run ki hain. Waqt seconds mein hai. Player ki raftar aur choices se farq aa sakta hai. Purani backup script ki encoding theek karne ke baad UTF-8 warning khatam hui. Nayi scripts ke run mein script errors nahi aaye.

| Level | Boss entry | Boss fight | Total | Phase | Result |
|---|---|---|---|---|---|
| 1 | 61.0 | 22 | 83 | 3 | won |
| 2 | 68.7 | 28 | 97 | 3 | won |
| 3 | 69.5 | 29 | 99 | 3 | won |
| 4 | 77.0 | 40 | 117 | 3 | won |
| 5 | 80.3 | 31 | 111 | 3 | won |
| 6 | 62.5 | 34 | 97 | 3 | won |
| 7 | 67.5 | 33 | 100 | 3 | won |
| 8 | 72.8 | 34 | 107 | 3 | won |
| 9 | 77.0 | 34 | 111 | 3 | won |
| 10 | 81.7 | 32 | 114 | 3 | won |
| 11 | 62.3 | 29 | 92 | 3 | won |
| 12 | 68.7 | 31 | 100 | 3 | won |
| 13 | 70.8 | 24 | 94 | 3 | won |
| 14 | 77.0 | 32 | 109 | 3 | won |
| 15 | 81.1 | 31 | 112 | 3 | won |
| 16 | 61.6 | 26 | 88 | 3 | won |
| 17 | 68.9 | 35 | 104 | 3 | won |
| 18 | 70.6 | 30 | 100 | 3 | won |
| 19 | 78.0 | 28 | 105 | 3 | won |
| 20 | 80.3 | 36 | 116 | 3 | won |
| 21 | 63.9 | 37 | 101 | 3 | won |
| 22 | 68.4 | 31 | 99 | 3 | won |
| 23 | 70.6 | 29 | 100 | 3 | won |
| 24 | 78.1 | 42 | 120 | 3 | won |
| 25 | 81.4 | 34 | 116 | 3 | won |
| 26 | 63.0 | 34 | 97 | 3 | won |
| 27 | 67.3 | 37 | 104 | 3 | won |
| 28 | 71.5 | 37 | 108 | 3 | won |
| 29 | 78.2 | 36 | 114 | 3 | won |
| 30 | 80.7 | 44 | 124 | 3 | won |
| 31 | 62.9 | 34 | 97 | 3 | won |
| 32 | 69.8 | 33 | 103 | 3 | won |
| 33 | 70.6 | 41 | 111 | 3 | won |
| 34 | 77.7 | 32 | 110 | 3 | won |
| 35 | 82.2 | 40 | 122 | 3 | won |
| 36 | 62.0 | 53 | 115 | 3 | won |
| 37 | 68.0 | 32 | 100 | 3 | won |
| 38 | 71.0 | 41 | 112 | 3 | won |
| 39 | 78.5 | 44 | 122 | 3 | won |
| 40 | 82.1 | 40 | 122 | 3 | won |
| 41 | 63.5 | 40 | 104 | 3 | won |
| 42 | 68.8 | 39 | 108 | 3 | won |
| 43 | 70.6 | 37 | 108 | 3 | won |
| 44 | 78.7 | 40 | 118 | 3 | won |
| 45 | 82.9 | 44 | 126 | 3 | won |
| 46 | 62.5 | 40 | 102 | 3 | won |
| 47 | 68.8 | 44 | 113 | 3 | won |
| 48 | 70.5 | 44 | 114 | 3 | won |
| 49 | 77.7 | 50 | 128 | 3 | won |
| 50 | 81.7 | 49 | 131 | 3 | won |
