// The Greek of the app. The code writes English, and this turns each line into Greek just before it is seen, on the page and in notifications.
// A new English line needs its Greek here: tools/greek.mjs lists the lines that have none.
var EL_TR = (() => {
  const D = {}, add = t => t.trim().split('\n').forEach(x => { const i = x.indexOf(' = '); D[x.slice(0, i)] = x.slice(i + 3); });
  add(`
Just say when = Μην ψάχνεις για spot
See who in your gym is offering to spot you. = Δες ποιος προσφέρεται ήδη στο gym σου
Continue with Google = Σύνδεση με Google
Continue with email = Σύνδεση με email
By continuing you accept the = Με τη σύνδεση δέχεσαι τους
and = και την
Terms = Όροι χρήσης
Privacy policy = Πολιτική απορρήτου
No connection = Δεν υπάρχει σύνδεση
Try again = Δοκίμασε ξανά
Sign out = Αποσύνδεση
Signing in = Σύνδεση
See it as a member = Δες το ως μέλος
See it from the start = Δες το από την αρχή
See the demo = Δες το demo
Sample people. Nothing here is real. = Φανταστικά άτομα. Τίποτα εδώ δεν είναι αληθινό.
What’s your email? = Το email σου
Your email = Το email σου
We send you a 6-digit code. No password. = Θα σου στείλουμε κωδικό 6 ψηφίων
Send me the code = Αποστολή κωδικού
Check your email = Δες το email σου
6-digit code = Κωδικός 6 ψηφίων
We sent a 6-digit code to = Στείλαμε κωδικό 6 ψηφίων στο
Continue = Συνέχεια
Not there? Look in your spam folder too. = Δεν ήρθε; Κοίτα και στα ανεπιθύμητα.
Send it again = Αποστολή ξανά
Sending = Αποστολή
Sent. Use the newest code. = Στάλθηκε. Βάλε τον πιο καινούργιο κωδικό.
That code isn’t right, or it’s too old. = Ο κωδικός δεν είναι σωστός ή έχει λήξει.
Too many tries. Wait a minute. = Πολλές προσπάθειες. Περίμενε ένα λεπτό.
That didn’t work. Try again, or use Google. = Δεν έγινε. Δοκίμασε ξανά, ή μπες με Google.
Sign-in was cancelled. = Η σύνδεση ακυρώθηκε.
Google sign-in didn’t work. Try again. = Η σύνδεση με Google δεν έγινε. Δοκίμασε ξανά.
Please sign in again. = Συνδέσου ξανά.
You’re in = Μπήκες
You did a spot = Κάνατε spot
Join and it counts for both of you. You start with your first spot done. = Γράψου, και μετράει και στους δύο. Ξεκινάς με το πρώτο spot έτοιμο.
Your first week = Η πρώτη σου εβδομάδα
/ 2 Spots = / 2 spots
Scan the QR = Σκάναρε το QR
at your gym = του gym σου
It’s at the front desk = Θα το βρεις στη ρεσεψιόν
Open the camera = Άνοιγμα κάμερας
My gym doesn’t have one = Δεν έχει QR το gym μου
Point it at the QR = Βάλε το QR μέσα στο πλαίσιο
Nothing is recorded = Δεν γράφει τίποτα
Open your phone’s camera and point it at the QR. = Άνοιξε την κάμερα του κινητού και σκάναρε το QR.
We can’t open the camera. Use your phone’s camera app on the QR. = Η κάμερα δεν ανοίγει από εδώ. Σκάναρε το QR με την κάμερα του κινητού.
That’s not a SpotStreak QR. = Αυτό δεν είναι QR του SpotStreak.
Be the first to know when it opens at your gym = Μάθε πρώτος πότε ανοίγει στο gym σου
We write to you only about this = Θα σου γράψουμε μόνο γι’ αυτό
Your gym = Το gym σου
Tell me = Ειδοποίησέ με
For adults, 18 and over. = Από 18 ετών.
Done = Έγινε
We email you as soon as it opens at = Θα σου στείλουμε email μόλις ανοίξει στο
Check your email address. = Κοίταξε ξανά το email σου.
Which gym? = Ποιο gym;
Not here yet? We ask them for you. = Δεν υπάρχει; Τους μιλάμε εμείς.
Type its name = Γράψε το όνομά του
Name of your gym = Όνομα του gym σου
SpotStreak is independent. It opens at gyms that want it. = Το SpotStreak είναι ανεξάρτητο. Ανοίγει στα gyms που το θέλουν.
I’m at my gym now = Είμαι στο gym μου τώρα
None of these = Κανένα από αυτά
isn’t here yet = δεν είναι ακόμα εδώ
Ask for it, and we tell the gym how many want it. = Πες μας ότι το θέλεις, και λέμε στο gym πόσοι είστε.
Ask for it = Το θέλω
Ask = Το θέλω
Not here yet = Δεν είναι ακόμα εδώ
Open now = Ανοιχτό
Another gym = Άλλο gym
is here = είναι εδώ
We tell the gym how many want it, never who. = Λέμε στο gym πόσοι το θέλουν, ποτέ ποιοι.
Join = Συμμετοχή
Tell me when it’s here = Ειδοποίησέ με όταν έρθει
Ask a friend to ask too = Πες το και σε έναν φίλο
We tell you the day it’s here = Θα σε ειδοποιήσουμε όταν έρθει
You’ll find it here when it starts = Θα το βρεις εδώ όταν ξεκινήσει
Be one of the first in = Μπες από τους πρώτους
Use another account = Άλλος λογαριασμός
Use another account? = Άλλος λογαριασμός;
You’re signed in as = Έχεις συνδεθεί ως
Your friend wants SpotStreak there. Ask too, and we start sooner. = Ο φίλος σου θέλει εκεί το SpotStreak. Πες το κι εσύ, να ξεκινήσει πιο γρήγορα.
I want it too = Το θέλω κι εγώ
I train somewhere else = Πάω σε άλλο gym
About you = Τα στοιχεία σου
You train at = Gym:
Change = Αλλαγή
First name = Όνομα
Year of birth = Έτος γέννησης
Select = Επιλογή
Nobody else sees your year of birth. = Δεν φαίνεται σε κανέναν
SpotStreak is for adults, 18 and over. = Το SpotStreak είναι για άτομα από 18 ετών.
I’ve already turned 18 = Έχω κλείσει τα 18
I’ll spot safely and with respect = Θα κάνω spot με ασφάλεια και σεβασμό
Would you choose someone without a face? = Θα διάλεγες κάποιον χωρίς φωτογραφία;
Show yours, so people choose you. = Βάλε τη δική σου για να σε διαλέγουν
Example = Παράδειγμα
Choose = Πάμε
You = Εσύ
You, right now = Εσύ, τώρα
Take a photo = Βγάλε φωτογραφία
Choose from gallery = Επιλογή από συλλογή
Seen only by people in your gym = Φαίνεται μόνο στο gym σου
We can’t see your face = Δεν φαίνεται το πρόσωπό σου
Only you in the photo = Μόνο εσύ στη φωτογραφία
Come a bit closer = Έλα λίγο πιο κοντά
Is this you? = Φαίνεσαι καλά;
Now show your face = Βάλε τη φωτογραφία σου
Show your face = Η φωτογραφία σου
Face the light and look at the camera = Στάσου προς το φως και κοίτα την κάμερα
We see more than one person = Βλέπουμε πάνω από ένα άτομο
Your face should fill most of the photo = Το πρόσωπο να γεμίζει τη φωτογραφία
This is how people find you in the gym = Έτσι θα σε βρίσκουν στο gym
So your spotter can find you = Για να σε βρίσκουν εύκολα
Clear face, no sunglasses = Καθαρό πρόσωπο, χωρίς γυαλιά ηλίου
Try another = Άλλη φωτογραφία
Use it anyway = Βάλε αυτή
Looks good = Ναι, αυτή
Checking… = Έλεγχος…
Later = Αργότερα
That file did not open. Try another photo. = Το αρχείο δεν άνοιξε. Δοκίμασε άλλη φωτογραφία.
Now open it from there = Τώρα άνοιξέ το από εκεί
Last step: put it on your phone = Βάλε το SpotStreak στο κινητό σου
Go to your home screen and tap this icon. Then you’re in. = Πήγαινε στην αρχική οθόνη και πάτα αυτό το εικονίδιο.
Then open it from there and sign in once more. = Μετά άνοιξέ το από εκεί και συνδέσου ξανά.
Then open it from there, and you’re in. = Μετά άνοιξέ το από εκεί
Add to my phone = Εγκατάσταση
Stay here = Μένω εδώ
Tap the menu = Πάτα το μενού
At the bottom right = Κάτω δεξιά
At the top right = Πάνω δεξιά
Tap the three dots = Πάτα τις τρεις τελείες
Tap = Πάτα
Tap the three dots, then = Πάτα τις τρεις τελείες, μετά
Add to = Προσθήκη σε
, then = , μετά
Home screen = Αρχική οθόνη
Add to Home screen = Προσθήκη στην αρχική οθόνη
Or Install = Ή Εγκατάσταση
At the bottom, in the middle = Κάτω, στη μέση
Scroll down to find it = Θα το βρεις πιο κάτω
You join in there = Συνεχίζεις από εκεί
Then open it from there = Μετά άνοιξέ το από εκεί
Not open yet. We tell you as soon as it is. = Δεν άνοιξε ακόμα. Θα σε ειδοποιήσουμε μόλις ανοίξει.
Open the new icon = Άνοιξε το νέο εικονίδιο
Sign in once more = Συνδέσου άλλη μία φορά
Open it from your home screen. = Άνοιξέ το από την αρχική οθόνη.
Didn’t open? = Δεν άνοιξε;
Copy the link = Αντιγραφή link
Back to the demo = Πίσω στο demo
Copying didn’t work here. Tap the dots at the top. = Η αντιγραφή δεν έγινε. Πάτα τις τελείες πάνω.
Don’t miss a spot = Μη χάσεις ούτε ένα spot
Don’t miss your first spot = Μη χάσεις το πρώτο σου spot
You only hear from us like this = Θα σου στέλνουμε μόνο τέτοια
Come and get your first spot = Έλα για το πρώτο σου spot
Your friend is in = Ο φίλος σου μπήκε
Your friend is in. = Ο φίλος σου μπήκε.
You both have a spotter = Έχεις κάποιον για spot
He spots you in a minute = Σε ένα λεπτό είναι εκεί
now = τώρα
Yes, tell me = Ενεργοποίηση ειδοποιήσεων
I’ll check it myself = Όχι τώρα
You won’t know when we open = Μάθε πρώτος πότε ανοίγει
You won’t know who wants a spot = Μάθε ποιος θέλει spot
Notifications are off = Ειδοποιήσεις κλειστές
Turn on = Άνοιγμα
this week = αυτή την εβδομάδα
week done = η εβδομάδα έκλεισε
the first one’s on us = το πρώτο από εμάς
1 day = 1 μέρα
week = εβδομάδα
weeks = εβδομάδες
Done, it happened = Έγινε
They didn’t come = Δεν ήρθε
They come to you = Έρχεται εκεί που είσαι
Wave, so they see you = Κούνα το χέρι σου, να σε δει
If they came, it counts for you both. = Αν ήρθε, μετράει και στους δύο.
It counts for you both. = Μετράει και στους δύο.
One step left = Ένα βήμα ακόμα
Put it on your phone = Βάλ’ το στο κινητό σου
Show me = Πώς;
We tell you the day soon = Θα σου πούμε τη μέρα σύντομα
We made it. See you there. = Τα καταφέραμε. Τα λέμε εκεί.
One of the first in = Από τους πρώτους
You’re early = Ήρθες νωρίς
ready so far = έτοιμοι ως τώρα
Who’s your spotter? = Με ποιον προπονείσαι;
Come together, and you both have one. = Ελάτε μαζί, να έχετε κι οι δύο spot
Bring your spotter = Φέρε έναν φίλο
Your spotter isn’t in yet = Ο φίλος σου δεν μπήκε ακόμα
Ask them again, it takes a minute. = Πες του το ξανά, θέλει ένα λεπτό.
Who else do you train with? = Με ποιον άλλον προπονείσαι;
Bring one more = Φέρε άλλον έναν
Bring a friend too = Φέρε κι εσύ έναν φίλο
Only the photo is missing. = Λείπει μόνο η φωτογραφία.
Come together, and you both have a spotter. = Ελάτε μαζί, να έχετε κι οι δύο spot.
Say it too, so more people come. = Πες το κι εσύ, να έρθουν κι άλλοι.
Say it first, so others come too. = Πες το πρώτος, να έρθουν κι άλλοι.
I’m coming too = Έρχομαι κι εγώ
I’m coming = Έρχομαι
I can’t make it = Δεν μπορώ τελικά
hours = ώρες
min = λεπτά
sec = δευτ.
day = μέρα
days = μέρες
week streak = εβδομάδες
Start your streak = Ξεκίνα το streak
Last day = Λήγει σήμερα
1 day left = Λήγει αύριο
Week done = Η εβδομάδα έκλεισε
First one’s on us = Το πρώτο από εμάς
1 more keeps it alive = Ακόμα 1 για να συνεχίσει
2 more keep it alive = Ακόμα 2 για να συνεχίσει
1 more starts it = Ακόμα 1 για να ξεκινήσει
2 more start it = Ακόμα 2 για να ξεκινήσει
Change a life = Άλλαξε μια ζωή
Change someone’s life = Άλλαξε τη ζωή κάποιου
You earned it = Το κέρδισες
On its way = Στον δρόμο
Take it = Πάρ’ τον
Done this year = Έγινε φέτος
1 free month = 1 μήνας δώρο
You’re live = Είσαι live
Go live = Μπες live
No one live yet = Κανείς live ακόμα
First one here = Πρώτος εδώ
Someone new? = Κάνατε spot;
You gave or got a spot = Κι ας μην έχει SpotStreak
Add = QR
Add someone new = Πρόσθεσε κάποιον καινούργιο
I’m in = Πάμε
Coach = Coach
New here = Νέο μέλος
You’re the first one live = Είσαι ο πρώτος live
Be the first one live = Μπες πρώτος live
We tell you when someone is in. = Θα σε ειδοποιήσουμε μόλις μπει κάποιος.
We tell you the moment someone is in. = Θα σε ειδοποιήσουμε μόλις μπει κάποιος.
Keep the app open to see when someone is in. = Κράτα ανοιχτή την εφαρμογή για να δεις ποιος μπαίνει.
Go live and others will follow. = Μπες live, και θα μπουν κι άλλοι.
That’s when your gym is busiest. = Τότε έχει τον περισσότερο κόσμο.
Nothing came? = Δεν ήρθε τίποτα;
Tap one. It comes to your phone. = Πάτα μία. Θα έρθει στο κινητό σου.
Northside Gym = Northside Gym
Offers open at the gym = Ανοίγει μέσα στο gym
You see who can spot you when you’re there. = Βλέπεις ποιος προσφέρεται όταν είσαι εκεί.
Your streak is safe. = Το streak σου δεν χάνεται.
I’m at the gym = Είμαι στο gym
Go live to see who’s here = Μπες live για να δεις ποιοι είναι εδώ
It’s on = Ανοίξαμε
Step in = Μπες
8 people = 8 άτομα
are ready to spot = είναι διαθέσιμα για spot
is ready to spot = είναι διαθέσιμο για spot
You don’t see each other = Δεν βλέπετε ο ένας τον άλλον
Be their first spot = Κάνε του το πρώτο spot
No spots together yet = Κανένα spot μαζί ακόμα
Spot twice and you’re crew = Με 2 spots γίνεστε crew
1 spot together = 1 spot μαζί
Already counted this week = Μέτρησε ήδη αυτή την εβδομάδα
You’re crew = Είστε crew
One more and you’re crew = Άλλο ένα και γίνεστε crew
people helped = έχει βοηθήσει
Live now = Live τώρα
Not live now = Όχι live τώρα
Unblock = Κατάργηση αποκλεισμού
What’s the plan? = Τι κάνουμε;
Quick spot = Γρήγορο spot
someone behind you for one set = «Έλα λίγο πίσω μου, για ένα σετ»
Take turns = Εναλλάξ
share the exercise, set by set = «Ένα σετ εσύ, ένα εγώ»
Help with form = Τσεκ τεχνικής
someone checks how you lift = «Δες λίγο αν το κάνω σωστά»
Film my set = Βίντεο
someone films you on your phone = «Τράβα με ένα βίντεο στο σετ»
Where are you? = Πού είσαι;
Your top today? = Τι μπλούζα φοράς;
Bench press = Πάγκος
Incline bench = Επικλινής
Squat rack = Squat rack
Smith machine = Smith
Leg press = Leg press
Pull-up bar = Μονόζυγο
Dumbbell area = Αλτήρες
Dumbbells = Αλτήρες
Cables = Τροχαλίες
Treadmills = Διάδρομοι
Entrance = Ρεσεψιόν
Somewhere else = Κάπου αλλού
At the gym = Στο gym
Black = Μαύρη
White = Λευκή
Grey = Γκρι
Red = Κόκκινη
Blue = Μπλε
Green = Πράσινη
Pink = Ροζ
Other = Άλλη
Colourful = Πολύχρωμη
Send = Αποστολή
Cancel = Ακύρωση
We check your location only while you use the app, and never keep your route. = Κοιτάμε την τοποθεσία σου μόνο όταν έχεις ανοιχτή την εφαρμογή. Δεν κρατάμε ποτέ τη διαδρομή σου.
Not now = Όχι τώρα
Spot on = Spot on
You met = Βρεθήκατε
Now go lift. One of you taps when it’s done. = Καλή προπόνηση! Μόλις τελειώσετε, το πατάει ένας από τους δύο.
Spot done = Το spot έγινε
It didn’t happen = Δεν έγινε
Wave your phone = Κούνα το κινητό σου
Can’t make it = Δεν μπορώ τελικά
They know = Το ξέρει
I need 2 min = Θέλω 2 λεπτά
Can’t find them = Δεν βρισκόμαστε
seconds to answer = δευτερόλεπτα για απάντηση
Let’s go = Πάμε
After this set = Μετά από αυτό το σετ
Got it, I’m in = Εντάξει, πάμε
Your week is finished. You can spot each other again, but it won’t add to your streak. = Η εβδομάδα σου έκλεισε. Μπορείτε να κάνετε κι άλλο spot, αλλά δεν μετράει στο streak.
You can spot each other again, but it won’t add to your streak. For that, you need someone else. = Μπορείτε να κάνετε κι άλλο spot, αλλά δεν μετράει στο streak. Για να μετρήσει, χρειάζεσαι άλλον.
Try again in a minute. = Δοκίμασε ξανά σε ένα λεπτό.
Back to the list = Πίσω στη λίστα
1/2 this week = 1/2 αυτή την εβδομάδα
Your week was already done = Η εβδομάδα σου είχε ήδη κλείσει
Your week needs someone new = Χρειάζεσαι και άλλο άτομο
2 spots with 2 people = 2 spots με 2 άτομα
One more person finishes it = Άλλο ένα άτομο και κλείνει
This one adds to your total = Αυτό μετράει στο σύνολό σου
All good = Όλα καλά
Something went wrong = Κάτι πήγε στραβά
Time for a new streak = Ώρα για νέο streak
You missed a week, so your streak starts again. = Έχασες μια εβδομάδα, οπότε το streak ξεκινάει από την αρχή.
Let’s go again = Πάμε ξανά
You had their back. = Ήσουν εκεί όταν χρειάστηκε.
Any time = Όποτε θέλει
Yes, we met = Ναι, βρεθήκαμε
No, nobody came = Όχι, δεν ήρθε κανείς
OK = OK
Your live is on hold = Το live σου σταμάτησε για λίγο
We’re looking into something. There’s nothing you need to do now. = Ελέγχουμε κάτι. Δεν χρειάζεται να κάνεις τίποτα.
You said yes and didn’t come. If you can’t go, tap Can’t make it. That costs you nothing. = Είπες ναι και δεν πήγες. Αν δεν μπορείς, πάτα «Δεν μπορώ τελικά». Δεν χάνεις τίποτα.
Go live every time you’re here? = Να μπαίνεις live κάθε φορά που είσαι εδώ;
It turns on when you open the app at your gym. = Ανοίγει μόνο του όταν ανοίγεις την εφαρμογή στο gym σου.
Yes, every time = Ναι, κάθε φορά
Just today = Μόνο σήμερα
Your streak = Το streak σου
Every finished week adds one. One missed week every 2 months is on us. = Κάθε εβδομάδα που κλείνεις μετράει μία. Μία χαμένη κάθε 2 μήνες δεν τη μετράμε.
A finished week is 2 spots with 2 different people. = Μια εβδομάδα μετράει με 2 spots, με 2 διαφορετικά άτομα.
Giving a spot and getting one both count. = Μετράει και να κάνεις και να σου κάνουν.
Got it = Εντάξει
Spot with someone new? = Κάνατε spot;
Close = Κλείσιμο
Who had whose back? = Ποιος έκανε spot;
They spotted me = Μου έκανε spot
I spotted them = Του έκανα spot
Only the photo is missing. Then your spot counts for both of you. = Λείπει μόνο η φωτογραφία. Μετά μετράει και στους δύο.
Send a reminder = Αποστολή υπενθύμισης
Bring someone else in = Φέρε κι άλλον
You already added one this week. They can still join. = Πρόσθεσες ήδη έναν αυτή την εβδομάδα. Μπορεί όμως να γραφτεί.
They scan this, join, and it counts for you both. = Το σκανάρει, γράφεται, και μετράει και στους δύο.
Send a link instead = Αποστολή με link
Your spot counts for both of you. = Το spot μετράει και στους δύο.
Their first spot is with you. = Έκανε το πρώτο spot μαζί σου.
This week = Αυτή η εβδομάδα
Nice = Ωραία
You’re already in = Είσαι ήδη μέσα
That code is for someone new. Next time use Go live, and your spot counts. = Ο κωδικός είναι για κάποιον καινούργιο. Την άλλη φορά μπες live, και το spot μετράει.
That code was already used, or it’s over a day old. You can still join. = Ο κωδικός χρησιμοποιήθηκε ή έληξε. Μπορείς όμως να γραφτείς.
Did the front desk add it? = Τον πέρασε η ρεσεψιόν;
Yes, it’s added = Ναι, τον πέρασε
Not yet = Όχι ακόμα
What happened? = Τι έγινε;
Made me uncomfortable = Με έκανε να νιώσω άβολα
Unsafe spot = Επικίνδυνο spot
Didn’t show up = Δεν ήρθε
Fake photo = Ψεύτικη φωτογραφία
Just block = Μόνο αποκλεισμός
Thank you. A person will read it. = Ευχαριστούμε. Θα το διαβάσει άνθρωπος.
Blocked. They won’t know. = Αποκλείστηκε. Δεν θα το μάθει.
Report or block = Αναφορά ή αποκλεισμός
Delete your account? = Διαγραφή λογαριασμού;
Your streak, crew and photo are gone for good. = Το streak, το crew και η φωτογραφία σου χάνονται για πάντα.
Delete my account = Διαγραφή λογαριασμού
Keep it = Τον κρατάω
Change your name = Άλλαξε όνομα
Save = Αποθήκευση
Your friend gets this = Ο φίλος σου θα πάρει αυτό
In the real app it opens in your messages, and you can change it. = Στην κανονική εφαρμογή ανοίγει στα μηνύματά σου, και μπορείς να το αλλάξεις.
Then it opens like any other app, and it can tell you when someone needs a spot. = Ανοίγει σαν όλες τις εφαρμογές, και σε ειδοποιεί όταν κάποιος σου λέει πάμε.
Then it opens like any other app, and it can tell you when your gym starts. = Ανοίγει σαν όλες τις εφαρμογές, και σε ειδοποιεί όταν ξεκινήσει το gym σου.
They came = Ήρθε, χάρη σε σένα
Only your photo is missing. Add it and you’re ready. = Λείπει μόνο η φωτογραφία σου. Βάλ’ τη και μπήκες.
Add your photo now, so you can go live. = Βάλε τώρα φωτογραφία, για να μπεις live.
You made that happen. Show them around. = Εσύ το έκανες. Δείξε του τα κατατόπια.
I will = Πάω
On iPhone, that’s how we can tell you when someone is in. = Στο iPhone, μόνο έτσι μπορούμε να σε ειδοποιούμε.
On iPhone, that’s how we can tell you when your friend joins. = Στο iPhone, μόνο έτσι μπορούμε να σε ειδοποιούμε.
On iPhone, that’s how we can tell you when it opens. = Στο iPhone, μόνο έτσι μπορούμε να σε ειδοποιούμε.
Never miss a request = Να μη χάνεις κανένα spot
Know when they’re in? = Να σου πούμε όταν μπει;
We’ll tell you when it opens = Θα σου πούμε πότε ανοίγει
You can lock your phone. We tell you when someone is in. = Μπορείς να κλειδώσεις το κινητό. Θα σε ειδοποιήσουμε.
We tell you when your friend joins, and when the gym opens. = Θα σε ειδοποιήσουμε όταν μπει ο φίλος σου και όταν ανοίξει το gym.
You also hear from us when your friend joins. = Θα σε ειδοποιήσουμε και όταν μπει ο φίλος σου.
Turn on notifications = Ενεργοποίηση ειδοποιήσεων
That week was on us = Αυτή η εβδομάδα δεν μετράει
Coming soon. We can tell you when it opens. = Έρχεται σύντομα. Μπορούμε να σε ειδοποιήσουμε.
It’s right where you are. = Είναι εκεί που βρίσκεσαι.
Yes = Ναι
No, it’s another gym = Όχι, είναι άλλο gym
They scan, and they’re in = Σκανάρουν και μπήκαν
Wait until they tap Yes, tell me. Then the next one. = Περίμενε να ανοίξουν και τις ειδοποιήσεις. Μετά ο επόμενος.
Stay until both are green. = Μείνε μέχρι να γίνουν και τα δύο πράσινα.
Photo = Φωτογραφία
Send my link = Αποστολή του link μου
What to say = Τι λες
Almost in = Σχεδόν μέσα
Test notifications = Δοκιμή ειδοποιήσεων
Gifts from = Δώρα από το
Who comes to mind? = Ποιος σου έρχεται στο μυαλό;
Their first name = Το μικρό του όνομα
For someone who has never been a member. = Για κάποιον που δεν έχει γραφτεί ποτέ στο gym.
We believe fitness can change a life = Πιστεύουμε ότι η γυμναστική μπορεί να αλλάξει μια ζωή
Do you believe it too? = Το πιστεύεις κι εσύ;
I do = Ναι, το πιστεύω
You have the power to = Έχεις τη δύναμη να
Then you have the power to = Τότε έχεις τη δύναμη να
change = αλλάξεις
someone’s life = τη ζωή κάποιου
You are now capable of = Τώρα μπορείς
changing someone’s life = να αλλάξεις μια ζωή
Everyone who trains had a first day. You can give someone theirs. = Όλοι είχαμε μια πρώτη μέρα στο gym. Μπορείς να χαρίσεις σε κάποιον τη δική του.
One free workout, from you. It costs you nothing. = Μία δωρεάν προπόνηση, από σένα. Δεν σου κοστίζει τίποτα.
I know who = Ξέρω σε ποιον
Let me think = Θα το σκεφτώ
Invite = Πρόσκληση
free month = μήνας δώρο
free months = μήνες δώρο
For the front desk. Add the free month first, then tap. = Για τη ρεσεψιόν: πέρασε πρώτα τον μήνα, και μετά πάτα.
For the front desk. Add the free months first, then tap. = Για τη ρεσεψιόν: πέρασε πρώτα τους μήνες, και μετά πάτα.
Month added = Ο μήνας πέρασε
You earned it. Show it when you renew. = Τον κέρδισες. Δείξ’ τον όταν ανανεώσεις.
Show it at the front desk = Δείξ’ το στη ρεσεψιόν
Because of you = Χάρη σε σένα
1 first step = 1 πρώτο βήμα
Done. Enjoy your free time. = Έγινε. Καλές προπονήσεις!
helped you = σε βοήθησαν
Your crew = Το crew σου
Only you can see this = Το βλέπεις μόνο εσύ
no spots yet = κανένα spot ακόμα
No spots yet = Κανένα spot ακόμα
Live = Live
Do 2 spots with the same person and they join your crew. = Με 2 spots με το ίδιο άτομο, μπαίνει στο crew σου.
Spotted you = Σου έκαναν spot
You spotted = Έκανες spot
Nobody yet. Go live on Home to help someone. = Κανείς ακόμα. Μπες live από την αρχική.
Nobody yet. Tap I’m in on Home. = Κανείς ακόμα. Πάτα «Πάμε» στην αρχική.
Your spots = Τα spots σου
Back = Πίσω
Settings = Ρυθμίσεις
Your profile = Το προφίλ σου
Change photo = Αλλαγή φωτογραφίας
How it works = Πώς λειτουργεί
Member = Μέλος
Notifications = Ειδοποιήσεις
Notification = Ειδοποίηση
Go live when I’m at the gym = Αυτόματα live στο gym
Change my name = Αλλαγή ονόματος
Put SpotStreak on my phone = Το SpotStreak στο κινητό μου
Privacy and safety = Απόρρητο και ασφάλεια
Language = Γλώσσα
Admin (sample) = Admin (δείγμα)
Test controls = Δοκιμές
Try it = Δοκιμές
You ask = Λες εσύ πάμε
They ask you = Σου λένε πάμε
At the door = Τοποθεσία
Hourglass = Κλεψύδρα
My first spot today = Πρώτο spot της μέρας
My second spot today = Δεύτερο spot της μέρας
They can’t find me = Δεν με βρίσκει
They didn’t show up = Δεν ήρθε
I forgot to tap Done = Ξέχασα το «Έγινε»
Someone says let’s go = Κάποιος μου λέει πάμε
I’m not at the gym = Δεν είμαι στο gym
My location is off = Κλειστή τοποθεσία
Leave the demo = Έξοδος από το demo
Blocked people = Αποκλεισμένοι
Nobody = Κανείς
Your account is closed = Ο λογαριασμός σου έκλεισε
A person read the report and decided. This isn’t allowed in our = Την αναφορά τη διάβασε άνθρωπος. Αυτό δεν επιτρέπεται στους
Opens when your friend is in = Ανοίγει όταν μπει ο φίλος σου
The request closed. = Το αίτημα έκλεισε.
No worries, we asked someone else. = Κανένα πρόβλημα, το είπαμε σε άλλον.
You’re live today. = Είσαι live για σήμερα.
Done. You can change it in Settings. = Έγινε. Το αλλάζεις από τις Ρυθμίσεις.
Good. Thanks for telling us. = Ωραία. Ευχαριστούμε που μας το είπες.
Sorry about that. Thanks for telling us. = Λυπούμαστε. Ευχαριστούμε που μας το είπες.
Link copied. = Το link αντιγράφηκε.
Copied. = Αντιγράφηκε.
Done. We’ll tell you. = Έγινε. Θα σε ειδοποιήσουμε.
You missed a week. = Έχασες μια εβδομάδα.
New week. 2 new spots to go. = Νέα εβδομάδα. Θέλεις 2 spots.
In the real app this opens your messages. = Στην κανονική εφαρμογή ανοίγουν τα μηνύματά σου.
In the real app your phone asks, and you get the icon. = Στην κανονική εφαρμογή ρωτάει το κινητό σου, και μπαίνει το εικονίδιο.
Add them when you’re at the gym. = Πρόσθεσέ τον όταν είσαι στο gym.
This browser can’t show notifications. Open the link in Chrome. = Αυτός ο browser δεν στέλνει ειδοποιήσεις. Άνοιξε το link στο Chrome.
This browser can’t show notifications. = Αυτός ο browser δεν στέλνει ειδοποιήσεις.
Notifications are blocked for this page. Tap the icon left of the address, Permissions, Notifications, Allow. = Οι ειδοποιήσεις είναι κλειστές. Πάτα το εικονίδιο αριστερά από τη διεύθυνση, Άδειες, Ειδοποιήσεις, Να επιτρέπεται.
Notifications are blocked. Allow them for SpotStreak in your browser settings. = Οι ειδοποιήσεις είναι κλειστές. Άνοιξέ τες για το SpotStreak από τις ρυθμίσεις του browser.
Your phone asked if it may show notifications. Tap Allow, then try again. = Το κινητό ρώτησε για τις ειδοποιήσεις. Πάτα Να επιτρέπεται και δοκίμασε ξανά.
Add SpotStreak to your Home Screen first, then turn this on. = Βάλε πρώτα το SpotStreak στην αρχική οθόνη, και μετά άνοιξέ το.
This gym doesn’t allow filming. Choose something else. = Αυτό το gym δεν επιτρέπει βίντεο. Διάλεξε κάτι άλλο.
You can’t go live right now. = Δεν μπορείς να μπεις live τώρα.
That place changed. Choose again. = Το σημείο άλλαξε. Διάλεξε ξανά.
Finish a week first. = Κλείσε πρώτα μια εβδομάδα.
Write the name of your gym. = Γράψε το όνομα του gym σου.
Spots are closed right now. = Τα spots είναι κλειστά τώρα.
Add your photo first. = Βάλε πρώτα τη φωτογραφία σου.
You’re not at your gym right now. = Δεν είσαι στο gym σου τώρα.
They just got busy. Try someone else. = Μόλις απασχολήθηκε. Δοκίμασε άλλον.
You already have a spot open. = Έχεις ήδη ένα spot ανοιχτό.
That gym isn’t open yet. = Αυτό το gym δεν έχει ανοίξει ακόμα.
SpotStreak is for adults only. = Το SpotStreak είναι μόνο για ενήλικες.
You already gave this one. = Το έχεις δώσει ήδη.
Pick someone else this time. = Διάλεξε άλλον αυτή τη φορά.
That’s a lot of reports for one day. Try tomorrow. = Πολλές αναφορές για μια μέρα. Δοκίμασε αύριο.
We can’t find where you are. Turn location on for SpotStreak and try again. = Δεν βρίσκουμε πού είσαι. Άνοιξε την τοποθεσία για το SpotStreak και δοκίμασε ξανά.
You can’t close your own account. = Δεν μπορείς να κλείσεις τον δικό σου λογαριασμό.
They can’t bring themselves. = Δεν γίνεται με τον ίδιο λογαριασμό.
It’s too late for that. = Είναι αργά γι’ αυτό.
We can’t start here right now. = Δεν μπορούμε να ξεκινήσουμε εδώ τώρα.
That didn’t work. Try again. = Δεν έγινε. Δοκίμασε ξανά.
You’re offline. Try again when you’re back. = Δεν έχεις internet. Δοκίμασε ξανά μόλις συνδεθείς.
You’re offline. This is what we saw last. = Δεν έχεις internet. Βλέπεις την τελευταία εικόνα.
You’re offline. Offers may be out of date = Δεν έχεις internet. Μπορεί να έχουν αλλάξει
Check your internet and try again. = Έλεγξε το internet και δοκίμασε ξανά.
They found someone else. Thanks anyway. = Βρήκε άλλον. Ευχαριστούμε.
That spot closed. No problem. = Το spot έκλεισε. Κανένα πρόβλημα.
We tell you when someone needs you. = Θα σε ειδοποιήσουμε όταν σε χρειαστούν.
We tell you the day here. = Θα σου πούμε εδώ τη μέρα.
Link copied. Send it to someone from your gym. = Το link αντιγράφηκε. Στείλ’ το σε κάποιον από το gym σου.
Link copied. Send it to them. = Το link αντιγράφηκε. Στείλ’ το.
Link copied. Send it to your gym friends. = Το link αντιγράφηκε. Στείλ’ το σε φίλους από το gym.
No gym here yet. Type its name. = Δεν υπάρχει gym εδώ ακόμα. Γράψε το όνομά του.
You’re live. We tell you when someone is in. = Είσαι live. Θα σε ειδοποιήσουμε.
You’re live. Keep SpotStreak open to get requests. = Είσαι live. Κράτα ανοιχτό το SpotStreak.
Too late, the request closed. = Πρόλαβε να κλείσει.
Cancelled. = Ακυρώθηκε.
Sent. Go together the first time. = Στάλθηκε. Την πρώτη φορά πηγαίνετε μαζί.
QR code = Κωδικός QR
Spots this week = Spots αυτή την εβδομάδα
Weeks finished = Εβδομάδες που έκλεισες
People ready = Έτοιμοι
Time until spots start = Χρόνος μέχρι τα spots
Time until opening = Χρόνος μέχρι να ανοίξει
Tell me when it opens = Ειδοποίησέ με όταν ανοίξει
Last question = Τελευταία ερώτηση
Last step = Τελευταίο βήμα
Demo: use a sample photo = Demo: έτοιμη φωτογραφία
Demo: opened from there = Demo: το άνοιξα από εκεί
Demo: on iPhone = Demo: σε iPhone
Demo: on Android = Demo: σε Android
Demo: your friend joins = Demo: μπαίνει ο φίλος σου
Demo: a week passes = Demo: περνάει μια εβδομάδα
Demo: the day is set = Demo: ορίζεται η μέρα
Demo: open the gym = Demo: ανοίγει το gym
Demo: finish the 30 weeks = Demo: κλείσε τις 30 εβδομάδες
Demo: light the heart = Demo: άναψε την καρδιά
Demo: see what they get = Demo: τι βλέπει εκείνος
Demo: they came = Demo: ήρθε
Demo: the gym joins = Demo: έρχεται το gym
Demo: Nick scans it = Demo: το σκανάρει ο Νίκος
Demo: try Northside = Demo: δοκίμασε Northside
The day is set. 2 weeks to go. = Η μέρα ορίστηκε. Σε 2 εβδομάδες.
8 days later: 32 are ready. = 8 μέρες μετά: 32 έτοιμοι.
50 are ready. = 50 έτοιμοι.
Not part of the app. They show every case. = Δεν είναι μέρος της εφαρμογής. Δείχνουν κάθε περίπτωση.
Someone wants a spot from me = Κάποιος μου λέει πάμε
Next week, this one missed = Επόμενη εβδομάδα, αυτή χάθηκε
Next week = Επόμενη εβδομάδα
Jump to week 30 = Πήγαινε στην εβδομάδα 30
Show the coach = Δείξε τον coach
Hide the coach = Κρύψε τον coach
My spotter didn’t come = Δεν ήρθε κανείς
Many people live = Πολλοί live
Only 3 people live = Μόνο 3 live
Bring people back = Να ξανάρθουν όλοι
Nobody is live = Κανείς live
Leave the gym = Φύγε από το gym
Arrive at the gym = Μπες στο gym
Before opening day = Πριν ανοίξει
Gym is open = Ανοιχτό gym
Spots are on = Ώρες με spots
Hours without spots = Ώρες χωρίς spots
iPhone steps, new iPhone = Βήματα iPhone, καινούργιο
iPhone steps, older iPhone = Βήματα iPhone, παλιότερο
Link opened from Instagram = Άνοιγμα από Instagram
Start over = Από την αρχή
7 days before = 7 μέρες πριν
24 hours before = 24 ώρες πριν
1 hour before = 1 ώρα πριν
The start = Η αρχή
A friend joins = Μπαίνει φίλος
The day moves = Αλλάζει η μέρα
Alex is on the way = Έρχεται ο Αλέξης
Maria needs a spot = Η Μαρία λέει πάμε
They joined with your link. = Μπήκε με το link σου.
One week to go = Έμεινε μία εβδομάδα
One hour to go = Έμεινε μία ώρα
We checked your report = Είδαμε την αναφορά σου
We closed that account. = Κλείσαμε εκείνον τον λογαριασμό.
We didn’t close the account. You still won’t see each other. = Δεν κλείσαμε τον λογαριασμό. Δεν θα βλέπετε όμως ο ένας τον άλλον.
We removed that photo and asked for a new one. = Αφαιρέσαμε τη φωτογραφία και ζητήσαμε νέα.
Open SpotStreak to see why. = Άνοιξε το SpotStreak για να δεις γιατί.
Add a new photo = Βάλε νέα φωτογραφία
We need a clear photo of your face. = Χρειαζόμαστε μια καθαρή φωτογραφία του προσώπου σου.
A spot doesn’t count any more = Ένα spot δεν μετράει πια
We changed your profile = Αλλάξαμε το προφίλ σου
Stay where you are. = Μείνε εκεί που είσαι.
You can change someone’s life = Μπορείς να αλλάξεις μια ζωή
You earned one free workout to give. = Κέρδισες μία δωρεάν προπόνηση να χαρίσεις.
You started it. = Μπήκε με το link σου.
You’re a coach on SpotStreak = Είσαι coach στο SpotStreak
Go live when you’re free to spot. = Μπες live όποτε μπορείς να κάνεις spot.
Still training? = Προπονείσαι ακόμα;
Tap to stay live. = Πάτα για να μείνεις live.
You’re not live any more = Δεν είσαι πια live
Someone asked for you. Open SpotStreak to go live again. = Κάποιος σου είπε πάμε. Άνοιξε το SpotStreak για να μπεις ξανά live.
About 2 minutes. Stay where you are. = Περίπου 2 λεπτά. Μείνε εκεί που είσαι.
Someone waited for you = Κάποιος σε περίμενε
If you can’t go, tap Can’t make it. It costs you nothing. = Αν δεν μπορείς, πάτα «Δεν μπορώ τελικά». Δεν χάνεις τίποτα.
No live for 1 day = Χωρίς live για 1 μέρα
No live for 7 days = Χωρίς live για 7 μέρες
Spot cancelled = Το spot ακυρώθηκε
No problem. Others are ready. = Κανένα πρόβλημα. Υπάρχουν κι άλλοι.
today = σήμερα
tomorrow = αύριο
Monday = Δευτέρα
Tuesday = Τρίτη
Wednesday = Τετάρτη
Thursday = Πέμπτη
Friday = Παρασκευή
Saturday = Σάββατο
Sunday = Κυριακή
Jan = Ιαν
Feb = Φεβ
Mar = Μαρ
Apr = Απρ
May = Μαΐ
Jun = Ιουν
Jul = Ιουλ
Aug = Αυγ
Sep = Σεπ
Oct = Οκτ
Nov = Νοε
Dec = Δεκ
Heraklion = Ηράκλειο
`);
  // Places with the right little word in front, for "at the bench press" and "go to the bench press".
  const AT = { 'bench press': 'στον πάγκο', 'incline bench': 'στον επικλινή', 'squat rack': 'στο rack', 'leg press': 'στο leg press', 'smith machine': 'στο Smith', 'pull-up bar': 'στο μονόζυγο', 'dumbbell area': 'στους αλτήρες', dumbbells: 'στους αλτήρες', cables: 'στις τροχαλίες', treadmills: 'δίπλα στους διαδρόμους', entrance: 'μπροστά στη ρεσεψιόν' };
  const at = p => p === 'your place' ? 'στη θέση σου' : AT[p.replace(/^the /, '').toLowerCase()] || 'στο ' + p.replace(/^the /, '');
  // A Greek name tells whether it takes ο or η. A name in English letters goes without.
  let names = {};
  const nm = n => names[n] || n, she = n => /[αάηήωώ]$/.test(n), he = n => /[α-ώ]ς$/.test(n);
  const the = n => (n = nm(n), he(n) ? 'ο ' + n : she(n) ? 'η ' + n : n), The = n => { const t = the(n); return t[0].toUpperCase() + t.slice(1); };
  const N = n => /^[αάεέηήιίοόυύωώκπτξψ]|^μπ|^ντ|^γκ/i.test(n) ? 'ν' : '';
  const him = n => (n = nm(n), he(n) ? 'τον ' + n.slice(0, -1) : she(n) ? 'τη' + N(n) + ' ' + n : n), to = n => { const h = him(n); return /^τ[οη]ν? /.test(h) ? 'σ' + h : 'σε ' + h; };
  // Days and hours: "Wednesday", "14 Jan", "5 PM" become Τετάρτη, 14 Ιαν, 17:00.
  const clk = t => t.replace(/\b(\d{1,2})(?::(\d\d))? (AM|PM)\b/gi, (_, h, m, x) => (h % 12 + (/p/i.test(x) ? 12 : 0)) + ':' + (m || '00'));
  const day = t => clk(t.replace(/\b[A-Z][a-z]+\b|\btoday\b|\btomorrow\b/g, w => D[w] || w).replace(/^on /, '').replace(/ at /g, ', '));
  const list = t => t.split(/, | and /).map(x => /^\d+ more$/.test(x) ? 'ακόμα ' + parseInt(x) : nm(x)).join(', ').replace(/, ([^,]*)$/, ' και $1');
  const wk = n => +n === 1 ? 'εβδομάδα' : 'εβδομάδες', pp = t => { const n = parseInt(t); return n + (n === 1 ? ' άτομο' : ' άτομα'); };
  const DAY = '(?:on )?(?:today|tomorrow|(?:Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day|\\d{1,2} [A-Z][a-z]{2})(?: \\d{1,2} [A-Z][a-z]{2})?', CLK = '\\d{1,2}(?::\\d\\d)? [AP]M';
  const R = [
    [/^(\d+) ready to spot you$/, (_, n) => n + (+n === 1 ? ' διαθέσιμος' : ' διαθέσιμοι') + ' για spot'],
    [/^(\d+\/2) spots this week$/, '$1 spots αυτή την εβδομάδα'],
    [/^(\d+\/2) spots$/, '$1 spots'],
    [/^(\d+) days$/, '$1 μέρες'],
    [/^(\d+) days left$/, 'Μένουν $1 μέρες'],
    [/^New week (.+)$/, (_, d) => 'Νέα εβδομάδα: ' + day(d)],
    [/^(\d+) weeks? to go$/, (_, n) => `σε ${n} ${wk(n)}`],
    [/^(\d+) free months$/, '$1 μήνες δώρο'],
    [/^(\d+) months added$/, 'Οι $1 μήνες πέρασαν'],
    [/^\/ (\d+) (?:in total|weeks)$/, '/ $1'],
    [/^(\d+) of (\d+) weeks$/, '$1 από $2 εβδομάδες'],
    [/^You did it this year\. The next one starts on (.+)\.$/, (_, d) => `Τα κατάφερες φέτος. Ο επόμενος ξεκινάει ${day(d)}.`],
    [/^Helped (\d+) (?:people|person)$/, 'Έχει βοηθήσει $1'],
    [/^(\d+) week (?:streak|SpotStreak)$/, (_, n) => `${n} ${wk(n)} streak`],
    [/^(\d+) spots together$/, '$1 spots μαζί'],
    [/^(\d+) (?:people|person)$/, (_, n) => pp(n)],
    [/^(\d+) spots?, seconds/, '$1 spots'],
    [/^(New here|\d+ spots?),$/, (_, t) => (D[t] || t) + ','],
    [/^(.+) is waiting for you\.$/, (_, n) => `${The(n)} σε περιμένει.`],
    [/^(.+) is waiting for you at$/, (_, n) => `${The(n)} σε περιμένει στο`],
    [/^(.+) is waiting for you$/, (_, n) => `${The(n)} σε περιμένει`],
    [/^Coach at (.+)$/, 'Coach στο $1'],
    [/^You blocked (.+)$/, (_, n) => `Απέκλεισες ${him(n)}`],
    [/^Ask (.+)$/, (_, n) => `Εσύ και ${the(n)}`],
    [/^Only (.+) will see it$/, (_, n) => `Θα το δει μόνο ${the(n)}`],
    [/^Asking (.+)$/, (_, n) => `Το λέμε ${to(n)}`],
    [/^You’re at (the .+|your place)$/, (_, p) => `Είσαι ${at(p)}`],
    [/^Stay at (.+)$/, (_, p) => `Μείνε ${at(p)}`],
    [/^Go to (the .+)$/, (_, p) => `Πήγαινε ${at(p)}`],
    [/^Find (.+)$/, (_, n) => `Βρες ${him(n)}`],
    [/^Stay where you are: (.+)\.$/, (_, p) => `Μείνε ${at(p)}.`],
    [/^(Quick spot|Take turns|Help with form|Film my set), (.+)\. Tap to answer\.$/, (_, k, p) => { const a = at(p); return `${k === 'Quick spot' ? a[0].toUpperCase() + a.slice(1) : D[k] + ', ' + a}. Πάτα για να απαντήσεις.`; }],
    [/^(.+)\. Tap to answer\.$/, (_, p) => `${D[p] || p}. Πάτα για να απαντήσεις.`],
    [/^(.+) is on the way$/, (_, n) => `Έρχεται ${the(n)}`],
    [/^At (the .+|your place)$/, (_, p) => { const a = at(p); return a[0].toUpperCase() + a.slice(1); }],
    [/^([A-Z][a-z]+) top$/, (_, c) => `${c === 'Colourful' ? 'Πολύχρωμη' : D[c] || c} μπλούζα`],
    [/^(.+) can’t find you$/, (_, n) => `${The(n)} δεν σε βρίσκει`],
    [/^(.+) needs 2 min$/, (_, n) => `${The(n)} θέλει 2 λεπτά`],
    [/^(.+) needs a spot$/, (_, n) => `${The(n)} λέει πάμε`],
    [/^(.+) is in after this set$/, (_, n) => `${The(n)} έρχεται μετά από αυτό το σετ`],
    [/^(.+), right now$/, (_, p) => `${D[p] || p}, τώρα`],
    [/^(.+), ([a-z]+) top$/, (_, n, c) => `${nm(n)}, ${c === 'colourful' ? 'πολύχρωμη' : (D[c[0].toUpperCase() + c.slice(1)] || c).toLowerCase()} μπλούζα`],
    [/^Demo: (.+) sees it$/, (_, n) => `Demo: το βλέπει ${the(n)}`],
    [/^Demo: it shows (\d+)$/, 'Demo: δείχνει $1'],
    [/^You helped (.+) today$/, (_, n) => `Έκανες spot ${to(n)}`],
    [/^(.+) had your back$/, (_, n) => `${The(n)} σου έκανε spot`],
    [/^You and (.+) already counted\. It adds to your total\.$/, (_, n) => `Με ${him(n)} μέτρησε ήδη. Μετράει στο σύνολό σου.`],
    [/^(.+) is in your crew$/, (_, n) => `${The(n)} είναι στο crew σου`],
    [/^Say thanks to (.+)$/, 'Πες ευχαριστώ'],
    [/^(.+) says thanks$/, (_, n) => `${The(n)} σου λέει ευχαριστώ`],
    [/^(.+) gets your thanks\.$/, (_, n) => `Το ευχαριστώ πήγε ${to(n)}.`],
    [/^Did (.+) come\?$/, (_, n) => `Ήρθε ${the(n)};`],
    [/^No live until (.+)$/, (_, d) => `Χωρίς live μέχρι ${day(d)}`],
    [/^(.+) is mid-set$/, (_, n) => `${The(n)} κάνει σετ τώρα`],
    [/^(.+) is ready now\.$/, (_, n) => `${The(n)} μπορεί τώρα.`],
    [/^(.+) already counted this week$/, (_, n) => `Με ${him(n)} μέτρησε ήδη αυτή την εβδομάδα`],
    [/^(.+) knows you need 2 min\.$/, (_, n) => `${The(n)} ξέρει ότι θέλεις 2 λεπτά.`],
    [/^(.+) knows you finish your set first\.$/, (_, n) => `${The(n)} ξέρει ότι τελειώνεις πρώτα το σετ.`],
    [/^(.+) only sees that you are mid-set\.$/, (_, n) => `${The(n)} βλέπει μόνο ότι κάνεις σετ.`],
    [/^We told (.+)\. No problem\.$/, (_, n) => `Το είπαμε ${to(n)}. Κανένα πρόβλημα.`],
    [/^(.+) can’t make it\.$/, (_, n) => `${The(n)} δεν μπορεί τελικά.`],
    [/^(.+) from your crew is live$/, (_, n) => `${The(n)} από το crew σου είναι live`],
    [/^(.+) is almost in$/, (_, n) => `${The(n)} σχεδόν μπήκε`],
    [/^(.+) won’t be told\. You won’t see each other again\.$/, (_, n) => `${The(n)} δεν θα το μάθει. Δεν θα ξαναδείτε ο ένας τον άλλον.`],
    [/^Remind (.+)$/, 'Αποστολή υπενθύμισης'],
    [/^You and (.+) are ready$/, (_, n) => `Εσύ και ${the(n)} είστε έτοιμοι`],
    [/^We told (.+) to wave\.$/, (_, n) => `Είπαμε ${to(n)} να κουνήσει το χέρι.`],
    [/^You and (\d+) more (.+)$/, (_, n, d) => `Εσύ και άλλοι ${n}, ${day(d)}`],
    [/^You and ([^ ]+(?: [A-ZΑ-Ω]\.?)?)$/, (_, n) => `Εσύ και ${the(n)}`],
    [/^1 friend is in$/, 'Μπήκε 1 φίλος'],
    [/^(\d+) friends are in$/, 'Μπήκαν $1 φίλοι'],
    [/^You’re No\. (\d+)$/, 'Είσαι το Νο $1'],
    [/^of (\d+) people$/, 'από $1 άτομα'],
    [/^Step (\d) of (\d)$/, 'Βήμα $1 από $2'],
    [/^(\d+) more, today$/, 'Λείπουν $1 για τον στόχο, σήμερα'],
    [/^(\d+) more, opens tomorrow$/, 'Λείπουν $1 για τον στόχο, ανοίγει αύριο'],
    [/^(\d+) more, (\d+) days left$/, 'Λείπουν $1 για τον στόχο, μένουν $2 μέρες'],
    [new RegExp(`^Opens (${DAY}), (${CLK})$`, 'i'), (_, d, c) => `Ανοίγει ${day(d.toLowerCase() === 'today' ? 'today' : d.toLowerCase() === 'tomorrow' ? 'tomorrow' : d)}, ${clk(c)}`],
    [/^Opens (.+), (\d+) of (\d+) ready$/, (_, d, a, b) => `Ανοίγει ${day(d)}, ${a} από ${b} έτοιμοι`],
    [new RegExp(`^Opens (${DAY})$`), (_, d) => `Ανοίγει ${day(d)}`],
    [/^Opening in Heraklion (.+)$/, (_, d) => `Ανοίγει στο Ηράκλειο ${day(d)}`],
    [/^Opening soon in Heraklion$/, 'Σύντομα στο Ηράκλειο'],
    [/^We’re now open in Heraklion$/, 'Ανοίξαμε στο Ηράκλειο'],
    [new RegExp(`^First spots (${DAY}), (${CLK})$`), (_, d, c) => `Πρώτα spots ${day(d)}, ${clk(c)}`],
    [new RegExp(`^Spots start (${DAY}), (${CLK})$`), (_, d, c) => `Τα spots ξεκινούν ${day(d)}, ${clk(c)}`],
    [/^Spots open (.+)$/, (_, d) => `Τα spots ανοίγουν ${day(d.replace(/^at /, ''))}`],
    [/^See you (\w+) at (.+)\.$/, (_, d, g) => `Τα λέμε ${day(d)} στο ${g}.`],
    [/^See you (.+?) at (.+)$/, (_, d, c) => `Τα λέμε ${day(d)}, ${clk(c)}`],
    [/^See you (.+)$/, (_, d) => `Τα λέμε ${day(d)}`],
    [/^(\d+) are coming (.+)$/, (_, n, d) => +n === 1 ? `Έρχεται 1, ${day(d)}` : `Έρχονται ${n}, ${day(d)}`],
    [/^Are you coming (.+)\?$/, (_, d) => `Θα έρθεις ${day(d)};`],
    [/^people asked for (.+)$/, 'άτομα θέλουν το $1'],
    [/^You’re one of the first to ask for (.+)$/, 'Είσαι από τους πρώτους που θέλουν το $1'],
    [/^Do you train at (.+)\?$/, 'Πας στο $1;'],
    [/^Is it (.+)\?$/, 'Είναι το $1;'],
    [/^Are you at (.+)\?$/, 'Είσαι στο $1;'],
    [/^with (.+)$/, (_, n) => `με ${him(n)}`],
    [/^A proposal for (.+)\. Sample people, nothing here is real\.$/, 'Πρόταση για το $1. Φανταστικά άτομα, τίποτα εδώ δεν είναι αληθινό.'],
    [/^for you, (.+)$/, 'για σένα, $1'],
    [/^Your (\d+) weeks? for the free month (?:is|are) safe\.$/, (_, n) => `${+n === 1 ? 'Η' : 'Οι'} ${n} ${wk(n)} για τον μήνα δώρο δεν χάνονται.`],
    [/^Every finished week adds one\. If you miss one, your streak starts again\. Your free week is back on (.+)\.$/, (_, d) => `Κάθε εβδομάδα που κλείνεις μετράει μία. Αν χάσεις μία, το streak ξεκινάει από την αρχή. Έχεις ξανά περιθώριο από ${day(d)}.`],
    [/^Finish (\d+) weeks within a year and (.+) gives you (a month|\d+ months) for free\. They don’t have to be in a row\. If you miss a week, the rest stay\.$/, (_, n, g, m) => `Κλείσε ${n} εβδομάδες μέσα σε έναν χρόνο, και το ${g} σου χαρίζει ${m === 'a month' ? 'έναν μήνα' : parseInt(m) + ' μήνες'}. Δεν χρειάζεται να είναι στη σειρά. Αν χάσεις μία, οι άλλες μένουν.`],
    [/^After this, (.+) leaves this page\.$/, 'Μετά φεύγει από αυτή τη σελίδα.'],
    [/^Your invitation(?: for (.+))? is on its way\. It works until your next one\.$/, (_, n) => `Η πρόσκληση${n ? ' για ' + him(n) : ''} στάλθηκε. Ισχύει μέχρι την επόμενη.`],
    [/^(\d+) more weeks? and you get one free workout to give\. You earn one every (\d+) weeks\.$/, (_, n, m) => `Ακόμα ${n} ${wk(n)} και χαρίζεις μία δωρεάν προπόνηση. Κερδίζεις μία κάθε ${m} εβδομάδες.`],
    [/^One free workout at (.+), from you\.$/, 'Μία δωρεάν προπόνηση στο $1, από σένα.'],
    [/^Invite (.+)$/, (_, n) => `Κάλεσε ${him(n)}`],
    [/^(\d+) first steps$/, '$1 πρώτα βήματα'],
    [/^(.+) started with your free workout$/, (_, l) => `${list(l)}: ξεκίνησαν με τη δωρεάν προπόνησή σου`],
    [/^You missed one, so we used your free week\. (?:Your (\d+)-week streak is safe\.|.*)$/, (_, n) => `Έχασες μία, αλλά το streak${n ? ' των ' + n + ' εβδομάδων' : ''} δεν χάνεται.`],
    [/^at (.+)$/, 'στο $1'],
    [/^Reason: (.+)$/, (_, r) => 'Λόγος: ' + ({ 'disrespect or harassment': 'έλλειψη σεβασμού ή παρενόχληση', 'unsafe spotting': 'επικίνδυνο spot', 'not showing up': 'δεν εμφανίζεται', 'fake photo': 'ψεύτικη φωτογραφία' }[r] || r)],
    [/^\. If you think it’s wrong, write to$/, '. Αν πιστεύεις ότι είναι λάθος, γράψε στο'],
    [/^Show all (\d+)$/, 'Προβολή όλων ($1)'],
    [/^You’re in, (.+)$/, 'Μπήκες, $1'],
    [/^No\. (\d+)$/, 'Νο $1'],
    [/^(No\. \d+|Member), brought (.+)$/, (_, a, b) => `${t1(a)}, έφερε ${pp(b)}`],
    [/^(.+), brought (.+)$/, (_, a, b) => `${t1(a)}, έφερες ${pp(b)}`],
    [/^Send it again in (\d+)$/, 'Αποστολή ξανά σε $1'],
    [/^Tap (.+)$/, (_, t) => `Πάτα ${D[t] || t}`],
    [/^Google doesn’t let you sign in inside (.+)\. It takes one tap\.$/, (_, a) => `Η Google δεν αφήνει σύνδεση μέσα από ${a === 'this app' ? 'αυτή την εφαρμογή' : 'το ' + a}. Θέλει ένα πάτημα.`],
    [/^Open it in (.+)$/, 'Άνοιξέ το στο $1'],
    [/^Open in (.+)$/, 'Άνοιγμα στο $1'],
    [/^Tap the dots at the top and choose to open it in your browser\. Or copy the link and paste it in (.+)\.$/, 'Πάτα τις τελείες πάνω και διάλεξε άνοιγμα στον browser. Ή αντίγραψε το link και βάλ’ το στο $1.'],
    [/^Link copied\. Paste it in (.+)\.$/, 'Το link αντιγράφηκε. Βάλ’ το στο $1.'],
    [/^Didn’t open\? The link is copied\. Paste it in (.+)\.$/, 'Δεν άνοιξε; Το link αντιγράφηκε. Βάλ’ το στο $1.'],
    [/^Point their camera here\. (.+) is already chosen\.$/, 'Βάλε την κάμερά τους εδώ. Το $1 είναι ήδη επιλεγμένο.'],
    [/^Go live to see who’s here$/, 'Μπες live για να δεις ποιοι είναι εδώ'],
    [/^I’m in, (.+)$/, (_, n) => `Πάμε με ${him(n)}`],
    [/^(\d+ week streak|Start your streak), (\d) of 2 spots this week\. How it works$/, (_, a, n) => `${t1(a)}, ${n}/2 spots αυτή την εβδομάδα. Πώς λειτουργεί`],
    [/^(.+?)(, coach)?, (Helped \d+ (?:people|person)|New here)$/, (_, n, c, h) => `${nm(n)}${c || ''}, ${t1(h)}`],
    [/^(\d)\. (.+)$/, (_, n, t) => `${n}. ${t1(t) || t}`],
    [/^Tap the three dots, then (.+)$/, 'Πάτα τις τρεις τελείες, μετά $1'],
    [/^Tap the three dots, then$/, 'Πάτα τις τρεις τελείες, μετά'],
    [/^No\. (\d+), (.+)$/, (_, n, t) => `Νο ${n}, ${t1(t) || t}`],
    // Notifications
    [/^Bring a friend from your gym\. First spots (.+)\.$/, (_, d) => `Φέρε έναν φίλο από το gym. Πρώτα spots ${day(d)}.`],
    [/^Half way: (\d+) ready$/, 'Είμαστε στα μισά: $1 άτομα'],
    [/^If each of you brings one, (.+) is full\.$/, 'Αν φέρει ο καθένας έναν, φτάσαμε τον στόχο.'],
    [/^Who from (.+) is still missing\? Send them your link\.$/, 'Ποιος λείπει από το $1; Στείλ’ του το link σου.'],
    [/^(\d+) ready\. It’s full on$/, 'Φτάσαμε τα $1 άτομα'],
    [/^New day: (.+)$/, (_, d) => 'Νέα μέρα: ' + day(d)],
    [/^We start (.+) at (.+)$/, (_, d, c) => `Ξεκινάμε ${day(d)}, ${clk(c)}`],
    [/^(?:See who’s ready to spot|Be one of the first to go live) at (.+)\.$/, 'Μπες από τους πρώτους live στο $1.'],
    [/^First spots at (\d.*M)\.$/, (_, c) => `Τα πρώτα spots στις ${clk(c)}.`],
    [/^First spots at (.+)\.$/, 'Τα πρώτα spots στο $1.'],
    [/^Bring your training partner\. First spots (.+)\.$/, (_, d) => `Φέρε κι αυτόν που προπονείσαι μαζί. Πρώτα spots: ${day(d)}.`],
    [/^(\d+) people are in at (.+)\.$/, '$1 άτομα από το $2 μπήκαν ήδη.'],
    [/^Only (\d+) to go$/, 'Λείπουν μόνο $1 άτομα'],
    [/^Bring a friend and (.+) opens\.$/, 'Φέρε έναν φίλο, και το $1 ανοίγει.'],
    [/^(.+) is open$/, 'Το $1 άνοιξε'],
    [/^You did it: (.+)$/, (_, t) => 'Τα κατάφερες: ' + t1(t)],
    [/^Show it at the front desk of (.+)\.$/, 'Δείξ’ το στη ρεσεψιόν του $1.'],
    [/^It counts for you and (.+)\.$/, (_, n) => `Μετράει σε σένα και ${to(n)}.`],
    [/^We took back the one with (.+)\.$/, (_, n) => n === 'someone' ? 'Αφαιρέσαμε ένα spot.' : `Αφαιρέσαμε αυτό με ${him(n)}.`],
    [/^You’re at (.+) now\.$/, 'Είσαι πια στο $1.'],
    [/^Your name is (.+) now\.$/, 'Το όνομά σου είναι πια $1.'],
    [/^You said yes and didn’t come, (\d+) times this month\.$/, 'Είπες ναι και δεν πήγες, $1 φορές αυτόν τον μήνα.'],
    [/^(.+) joined$/, (_, n) => `${The(n)} μπήκε`],
    [/^(.+) is in$/, (_, n) => `${The(n)} μπήκε`],
    [/^(.+) is added$/, 'Το $1 προστέθηκε'],
    [new RegExp(`^${DAY}, ${CLK}$`, 'i'), t => { const d = day(t.replace(/^(Today|Tomorrow)/, x => x.toLowerCase())); return d[0].toUpperCase() + d.slice(1); }],
    [/^(.+), (today|yesterday|last week|(\d+) (days|weeks) ago)$/, (_, p, w, n, u) => `${D[p] || p}, ${w === 'today' ? 'σήμερα' : w === 'yesterday' ? 'χθες' : w === 'last week' ? 'πριν 1 εβδομάδα' : `πριν ${n} ${u === 'days' ? 'μέρες' : 'εβδομάδες'}`}`],
  ];
  const back = new Map();
  const t1 = t => { if (Object.prototype.hasOwnProperty.call(D, t)) return D[t]; if (names[t]) return names[t]; for (const [r, f] of R) if (r.test(t)) return t.replace(r, f); return null; };
  // Gives Greek for a line, or the line itself when it has none. White space around it stays.
  const tr = t => { const m = /^(\s*)([\s\S]*?)(\s*)$/.exec(t), k = m[2].replace(/\s+/g, ' '); if (!/[A-Za-z]{2}/.test(k)) return t; const g = t1(k); if (g == null) return t; back.set(g, k); return m[1] + g + m[3]; };
  // On the buttons a place answers "Πού είσαι;": Στον πάγκο.
  tr.at = p => { if (back.has(p) || !/[A-Za-z]{2}/.test(p)) return p; const g = at(p); const t = g[0].toUpperCase() + g.slice(1); back.set(t, p); return t; };
  // Notifications are written as a pair, so that the title alone says what happened and the text says what to do.
  const DA = { Monday: 'τη Δευτέρα', Tuesday: 'την Τρίτη', Wednesday: 'την Τετάρτη', Thursday: 'την Πέμπτη', Friday: 'την Παρασκευή', Saturday: 'το Σάββατο', Sunday: 'την Κυριακή' };
  const on = t => { const m = /^(\w+)(?: (\d+) (\w+))?$/.exec(t.trim()); if (!m) return day(t); const w = m[1][0].toUpperCase() + m[1].slice(1); return (DA[w] || D[m[1].toLowerCase()] || day(m[1])) + (m[2] ? ` ${m[2]} ${D[m[3]] || m[3]}` : ''); };
  const cap = t => t[0].toUpperCase() + t.slice(1), pm = CLK;
  const P = [
    [/^(.+) is in$/, /^(Quick spot|Take turns|Help with form|Film my set), (.+)\. Tap to answer\.$/, (t, x) => [`${The(t[1])} λέει πάμε`, `Είναι ${at(x[2])}. Πάτα για να απαντήσεις.`]],
    [/^(.+) is on the way$/, /./, t => [`${The(t[1])} έρχεται`, 'Μείνε εκεί που είσαι.']],
    [/^(.+) is in after this set$/, /./, t => [`${The(t[1])} έρχεται σε λίγο`, 'Τελειώνει πρώτα το σετ. Περίπου 2 λεπτά.']],
    [/^(.+) needs 2 min$/, /./, t => [`${The(t[1])} θα αργήσει 2 λεπτά`, 'Έρχεται. Μείνε εκεί που είσαι.']],
    [/^Did (.+) come\?$/, /./, t => [`Ήρθε ${the(t[1])};`, 'Πάτα ναι, και μετράει και στους δύο.']],
    [/^(.+) can’t find you$/, /./, t => [`${The(t[1])} σε ψάχνει`, 'Κούνα το χέρι σου, να σε δει.']],
    [/^Spot cancelled$/, /./, () => ['Το spot ακυρώθηκε', 'Κανένα πρόβλημα, το streak σου δεν επηρεάζεται.']],
    [/^Spot done$/, /^It counts for you and (.+)\.$/, (t, x) => ['Το spot έγινε', `Εσύ και ${the(x[1])}. Δες το streak σου.`]],
    [/^(.+) says thanks$/, /./, t => [`${The(t[1])} σου λέει ευχαριστώ`, 'Για το spot που έκανες.']],
    [/^Still training\?$/, /./, () => ['Είσαι ακόμα στο gym;', 'Πάτα για να μείνεις live. Αλλιώς κλείνει μόνο του.']],
    [/^You’re not live any more$/, /./, () => ['Δεν είσαι πια live', 'Κάποιος σου είπε πάμε και δεν απάντησες. Μπες ξανά όποτε θέλεις.']],
    [RegExp(`^We start (.+) at (${pm})$`), /^First spots at (.+)\.$/, (t, x) => [`Ανοίγουμε ${on(t[1])} στις ${clk(t[2])}`, `Τότε ξεκινάνε τα spots στο ${x[1]}.`]],
    [RegExp(`^New day: (.+), (${pm})$`), /^First spots at (.+)\.$/, (t, x) => ['Άλλαξε η μέρα που ανοίγουμε', `Τα λέμε ${on(t[1])} στις ${clk(t[2])}, στο ${x[1]}.`]],
    [/^Half way: (\d+) ready$/, /./, t => [`Μπήκαν ήδη ${t[1]} άτομα`, 'Είμαστε στα μισά. Φέρε κι εσύ έναν φίλο.']],
    [/^Only (\d+) to go$/, /^Who from (.+) is still missing/, (t, x) => [+t[1] === 1 ? 'Λείπει μόνο 1 άτομο' : `Λείπουν μόνο ${t[1]} άτομα`, `Ξέρεις κάποιον από το ${x[1]}; Στείλε το link σου.`]],
    [/^(\d+) ready\. It’s full on$/, /^See you (\w+) at (.+)\.$/, (t, x) => [`Φτάσαμε τα ${t[1]} άτομα!`, `Τα λέμε ${on(x[1])} στο ${x[2]}.`]],
    [/^One week to go$/, RegExp(`First spots (.+), (${pm})\\.$`), (t, x) => ['Ανοίγουμε σε μία εβδομάδα', `Τα λέμε ${on(x[1])} στις ${clk(x[2])}. Φέρε κι έναν φίλο.`]],
    [/^One week to go$/, /./, () => ['Ανοίγουμε σε μία εβδομάδα', 'Λείπει μόνο η φωτογραφία σου. Βάλ’ τη τώρα.']],
    [RegExp(`^(Today|Tomorrow), (${pm})$`), /./, (t, x) => [`Ανοίγουμε ${on(t[1])} στις ${clk(t[2])}`, x[0] && /photo/.test(x.input) ? 'Βάλε φωτογραφία από τώρα, για να μπορείς να μπεις live.' : x.input.replace(/^(\d+) people are in at (.+)\.$/, 'Μπήκαν ήδη $1 άτομα από το $2.').replace(/^First spots at (.+)\.$/, 'Σε περιμένουμε στο $1.')]],
    [/^One hour to go$/, /^See you at (.+)\.$/, (t, x) => ['Ανοίγουμε σε μία ώρα', `Τα λέμε στο ${x[1]}.`]],
    [/^It’s on$/, / at (.+)\.$/, (t, x) => ['Ανοίξαμε!', `Είσαι στο ${x[1]}; Μπες live και δες ποιος είναι διαθέσιμος.`]],
    [/^(.+) (?:joined|is in)$/, /./, (t, x) => [`${The(t[1])} μπήκε στο SpotStreak`, /both of you/.test(x.input) ? 'Το spot σας μέτρησε και για τους δύο.' : /first spot is with you/.test(x.input) ? 'Το πρώτο spot το έκανε μαζί σου.' : 'Ήρθε από το link σου.']],
    [/^You did it: (\d+) free months?$/, /front desk of (.+)\.$/, (t, x) => [`Κέρδισες ${+t[1] === 1 ? '1 μήνα' : t[1] + ' μήνες'} δώρο`, `Δείξε το στη ρεσεψιόν του ${x[1]}.`]],
    [/^You can change someone’s life$/, /./, () => ['Μπορείς να αλλάξεις μια ζωή', 'Κέρδισες μία δωρεάν προπόνηση, για να τη χαρίσεις.']],
    [/^They came$/, /./, () => ['Η πρόσκλησή σου έπιασε τόπο', 'Μόλις ήρθε στο gym για την πρώτη προπόνηση. Πήγαινε να πεις ένα γεια.']],
    [/^Someone waited for you$/, /./, () => ['Κάποιος σε περίμενε για spot', 'Αν δεν προλαβαίνεις, πάτα «Δεν μπορώ τελικά». Δεν χάνεις τίποτα.']],
    [/^No live for (\d+) days?$/, /, (\d+) times/, (t, x) => [`Δεν μπαίνεις live για ${t[1]} ${+t[1] === 1 ? 'μέρα' : 'μέρες'}`, `Αυτόν τον μήνα είπες πάμε ${x[1]} φορές και δεν πήγες.`]],
    [/^Add a new photo$/, /./, () => ['Χρειάζεται νέα φωτογραφία', 'Βάλε μία που να φαίνεται καθαρά το πρόσωπό σου.']],
    [/^We checked your report$/, /./, (t, x) => ['Εξετάσαμε την αναφορά σου', /photo/.test(x.input) ? 'Αφαιρέσαμε τη φωτογραφία και ζητήσαμε νέα.' : /didn’t/.test(x.input) ? 'Ο λογαριασμός μένει ανοιχτός, αλλά δεν θα βλέπετε ο ένας τον άλλον.' : 'Κλείσαμε τον λογαριασμό που ανέφερες.']],
    [/^Your account is closed$/, /./, () => ['Ο λογαριασμός σου έκλεισε', 'Άνοιξε το SpotStreak για να δεις τον λόγο.']],
    [/^We changed your profile$/, /^You’re at (.+) now\.$/, (t, x) => ['Άλλαξε το gym σου', `Από εδώ και πέρα είσαι στο ${x[1]}.`]],
    [/^We changed your profile$/, /^Your name is (.+) now\.$/, (t, x) => ['Άλλαξε το όνομά σου', `Από εδώ και πέρα φαίνεσαι ως ${x[1]}.`]],
    [/^A spot doesn’t count any more$/, /with (.+)\.$/, (t, x) => ['Αφαιρέθηκε ένα spot', x[1] === 'someone' ? 'Δεν μετράει πια.' : `Αυτό με ${him(x[1])} δεν μετράει πια.`]],
    [/^Your gym is here$/, /^(.+) is on SpotStreak\./, (t, x) => ['Το SpotStreak ήρθε στο gym σου', `Άνοιξε στο ${x[1]}. Μπες από τους πρώτους.`]],
    [/^New report$/, /./, () => ['Νέα αναφορά', 'Άνοιξε το Admin για να τη διαβάσεις.']],
  ];
  tr.push = (t, b) => { for (const [p, q, f] of P) { const m = p.exec(t), x = m && q.exec(b || ''); if (x) return f(m, x); } return [tr(t), tr(b || '')]; };
  tr.names = o => { names = o; };
  // The English of a line that was turned into Greek, for the few buttons whose text is also their value.
  tr.en = t => back.get(t) ?? t;
  tr.has = t => t1(t.trim().replace(/\s+/g, ' ')) != null;
  return tr;
})();
