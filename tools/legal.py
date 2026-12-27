"""Writes terms.html, privacy.html, ambassador.html and their Greek versions. Run: python3 tools/legal.py
Fill these three before the public launch. Until then the pages say that they are not in force."""
NAME = ('Stavros Christodoulakis', 'Σταύρος Χριστοδουλάκης')   # full name in English and in Greek. A private person until there is a business
ADDRESS = ('', '')   # business address, when there is one
EMAIL = 'hello@spotstreak.com'     # contact address, also CONTACT in app.js
DATE = ('27 December 2026', '27 Δεκεμβρίου 2026')

READY = NAME[1] and EMAIL
MAIL = f'<a href="mailto:{EMAIL}">{EMAIL}</a>'
WHO = tuple(f'{NAME[k]}{", " + ADDRESS[k] if ADDRESS[k] else ""}. Email: {MAIL}' for k in (0, 1)) if READY else (
    f'Email: {MAIL}. Name: to be filled in.', f'Email: {MAIL}. Όνομα: συμπληρώνεται.')
WRITE = (f'write to {MAIL}', f'γράψε στο {MAIL}') if EMAIL else ('write to the address at the top of this page', 'γράψε στη διεύθυνση στην αρχή αυτής της σελίδας')

TERMS = [
[('Who we are', 'Ποιοι είμαστε'), (f'{WHO[0]}', f'{WHO[1]}'),
 ('You, other members, and public authorities can use the same address, in English or Greek. A person answers.',
  'Στην ίδια διεύθυνση μπορείς να γράψεις εσύ, άλλα μέλη και δημόσιες αρχές, στα ελληνικά ή τα αγγλικά. Απαντάει άνθρωπος.')],
[('What SpotStreak does', 'Τι κάνει το SpotStreak'),
 ('SpotStreak helps members of the same gym find someone to spot them. We make the introduction. The spot itself is between the two of you.',
  'Το SpotStreak βοηθάει μέλη του ίδιου γυμναστηρίου να βρουν κάποιον για spot. Εμείς σας φέρνουμε σε επαφή. Το ίδιο το spot γίνεται μεταξύ σας.'),
 ('Spotters are other members. A coach of your gym may also spot, and is marked as a coach. None of them work for us, and we don’t check their experience, training or background. A spot is not a training session, and help with your form is only another member’s opinion. SpotStreak doesn’t give training or medical advice.',
  'Όσοι κάνουν spot είναι άλλα μέλη. Μπορεί να κάνει spot και ένας coach του γυμναστηρίου σου, και τότε το γράφει δίπλα στο όνομά του. Κανείς τους δεν δουλεύει για εμάς, και δεν ελέγχουμε την εμπειρία, την εκπαίδευση ή το παρελθόν τους. Το spot δεν είναι προπόνηση με γυμναστή, και η βοήθεια με την τεχνική (Help with form) είναι μόνο η γνώμη ενός άλλου μέλους. Το SpotStreak δεν δίνει συμβουλές προπόνησης ή υγείας.'),
 ('SpotStreak is independent. It opens at gyms that agreed to it, but they don’t run it. If your gym isn’t here yet, we use its name only to count how many ask for it. The rules of your gym still apply.',
  'Το SpotStreak είναι ανεξάρτητο. Ανοίγει σε γυμναστήρια που συμφώνησαν, αλλά δεν το διαχειρίζονται εκείνα. Αν το δικό σου δεν είναι ακόμα εδώ, χρησιμοποιούμε το όνομά του μόνο για να μετράμε πόσοι το ζητούν. Οι κανόνες του γυμναστηρίου σου ισχύουν κανονικά.')],
[('Who can use it', 'Ποιος μπορεί να το χρησιμοποιήσει'),
 ('You must be 18 or older and allowed to train at the gym you choose. One account per person, with your real first name and a real, recent photo of you.',
  'Πρέπει να είσαι 18 ετών και πάνω και να έχεις δικαίωμα να προπονείσαι στο γυμναστήριο που διαλέγεις. Ένας λογαριασμός ανά άτομο, με το πραγματικό μικρό σου όνομα και μια αληθινή, πρόσφατη φωτογραφία σου.'),
 ('It’s free.', 'Είναι δωρεάν.')],
[('Stay safe', 'Ασφάλεια'),
 ('Lifting weights can cause serious injury, even with a spotter.', 'Τα βάρη μπορούν να προκαλέσουν σοβαρό τραυματισμό, ακόμα και με spotter.'),
 [('Only lift what you can handle, and only spot what you can hold.', 'Σήκωνε μόνο όσα μπορείς, και κάνε spot μόνο σε όσα μπορείς να κρατήσεις.'),
  ('Before you start, agree on the lift, the number of reps and when to help.', 'Πριν ξεκινήσετε, συμφωνήστε την άσκηση, τις επαναλήψεις και πότε χρειάζεται βοήθεια.'),
  ('Use safety bars or a rack whenever you can.', 'Χρησιμοποιείτε μπάρες ασφαλείας ή rack όποτε γίνεται.'),
  ('Either of you can say no or stop at any moment, for any reason.', 'Ο καθένας μπορεί να πει όχι ή να σταματήσει όποτε θέλει, για οποιονδήποτε λόγο.'),
  ('Don’t train or spot if you’re ill, injured, or have had alcohol or drugs.', 'Μην προπονείσαι και μην κάνεις spot αν είσαι άρρωστος, τραυματισμένος ή έχεις πιει αλκοόλ ή πάρει ουσίες.'),
  ('In an emergency call 112 and tell the gym’s staff.', 'Σε έκτακτη ανάγκη κάλεσε το 112 και ειδοποίησε το προσωπικό του γυμναστηρίου.')]],
[('Respect', 'Σεβασμός'),
 ('These are not allowed:', 'Δεν επιτρέπονται:'),
 [('harassment, unwanted touching, sexual comments, threats, hate or discrimination', 'παρενόχληση, ανεπιθύμητο άγγιγμα, σεξουαλικά σχόλια, απειλές, μίσος ή διακρίσεις'),
  ('pressing someone who said no', 'να πιέζεις κάποιον που είπε όχι'),
  ('a fake name, a photo of someone else, or a photo that is offensive', 'ψεύτικο όνομα, φωτογραφία άλλου ή προσβλητική φωτογραφία'),
  ('taking or sharing pictures of members without asking them', 'να φωτογραφίζεις μέλη ή να μοιράζεσαι εικόνες τους χωρίς να τους ρωτήσεις'),
  ('faking spots, or selling or buying accounts or spots', 'ψεύτικα spots, ή αγοραπωλησία λογαριασμών ή spots'),
  ('trying to break the app or collect other members’ data', 'να προσπαθείς να χαλάσεις την εφαρμογή ή να μαζέψεις δεδομένα άλλων μελών')]],
[('Reports, and closing an account', 'Αναφορές και κλείσιμο λογαριασμού'),
 (f'You can report or block anyone from their page in the app. They are not told that it was you. If you think something in SpotStreak is illegal, you can also {WRITE[0]}, even without an account.',
  f'Μπορείς να αναφέρεις ή να μπλοκάρεις οποιονδήποτε από τη σελίδα του στην εφαρμογή. Δεν του λέμε ότι ήσουν εσύ. Αν πιστεύεις ότι κάτι στο SpotStreak είναι παράνομο, {WRITE[1]}, ακόμα και χωρίς λογαριασμό.'),
 ('A person reads every report and decides. No computer closes an account on its own. We look at what was reported, how serious it is and whether it happened before. If these terms were broken, we can close the account. If you turned notifications on, we tell you what we decided.',
  'Κάθε αναφορά τη διαβάζει άνθρωπος και αποφασίζει. Κανένας υπολογιστής δεν κλείνει λογαριασμό μόνος του. Κοιτάμε τι αναφέρθηκε, πόσο σοβαρό είναι και αν έχει ξανασυμβεί. Αν παραβιάστηκαν αυτοί οι όροι, μπορούμε να κλείσουμε τον λογαριασμό. Αν έχεις ανοιχτές τις ειδοποιήσεις, σου λέμε τι αποφασίσαμε.'),
 ('Two things stop “live” by themselves. If you say yes to a spot and the other person tells us you didn’t come: the first time you get a message, the second time within 30 days you can’t go live for 1 day, and from the third for 7 days. Cancelling with “Can’t make it” never counts. And if two different people report you for harassment, live stops until a person has checked. '+f'If you think it’s wrong, {WRITE[0]} and a person looks at it.',
  'Δύο πράγματα σταματούν το live αυτόματα. Αν πεις ναι σε ένα spot και ο άλλος μας πει ότι δεν ήρθες: την πρώτη φορά παίρνεις μήνυμα, τη δεύτερη μέσα σε 30 ημέρες δεν μπορείς να γίνεις live για 1 ημέρα, και από την τρίτη για 7 ημέρες. Η ακύρωση με το «Can’t make it» δεν μετράει ποτέ. Και αν σε αναφέρουν για παρενόχληση δύο διαφορετικά άτομα, το live σταματά μέχρι να το ελέγξει άνθρωπος. '+f'Αν πιστεύεις ότι είναι λάθος, {WRITE[1]} και το κοιτάει άνθρωπος.'),
 (f'If we close your account, the app shows you the reason. If you think we got it wrong, {WRITE[0]} within six months. We read it again and answer you. You can also go to court.',
  f'Αν κλείσουμε τον λογαριασμό σου, η εφαρμογή σου δείχνει τον λόγο. Αν πιστεύεις ότι κάναμε λάθος, {WRITE[1]} μέσα σε έξι μήνες. Το ξανακοιτάμε και σου απαντάμε. Μπορείς επίσης να πας στα δικαστήρια.'),
 ('If someone is in danger or a crime took place, call the police first.', 'Αν κάποιος κινδυνεύει ή έγινε έγκλημα, κάλεσε πρώτα την αστυνομία.')],
[('What your gym gives', 'Τι δίνει το γυμναστήριό σου'),
 ('SpotStreak is free for you. A gym can pay us to have it. You never pay, and the gym doesn’t choose who spots you.', 'Το SpotStreak είναι δωρεάν για σένα. Ένα γυμναστήριο μπορεί να μας πληρώνει για να το έχει. Εσύ δεν πληρώνεις ποτέ, και το γυμναστήριο δεν διαλέγει ποιος θα σου κάνει spot.'),
 ('Some gyms also give gifts. You see them in the app only if yours does:', 'Κάποια γυμναστήρια δίνουν και δώρα. Τα βλέπεις στην εφαρμογή μόνο αν τα δίνει το δικό σου:'),
 [('A free month, for members who finish 30 weeks within a year. The front desk adds it.', 'Έναν δωρεάν μήνα, σε όσους ολοκληρώσουν 30 εβδομάδες μέσα σε έναν χρόνο. Τον προσθέτει η ρεσεψιόν.'),
  ('One free workout to give, every 4 weeks you finish. It is for an adult who has never been a member there. It works once, until your next one comes.', 'Μία δωρεάν προπόνηση για να τη χαρίσεις, κάθε 4 εβδομάδες που ολοκληρώνεις. Είναι για ενήλικα που δεν ήταν ποτέ μέλος εκεί. Ισχύει μία φορά, μέχρι να έρθει η επόμενη.')],
 ('The gifts come from the gym, and it is responsible for them. The guest follows the rules of the gym. Gifts have no cash value and can’t be sold. A gym can stop them at any time: a free month you already earned stays yours, and invitations that were not used stop. If you don’t get a month you earned, write to us and we ask the gym.', 'Τα δώρα τα δίνει το γυμναστήριο και έχει την ευθύνη για αυτά. Ο καλεσμένος ακολουθεί τους κανόνες του γυμναστηρίου. Τα δώρα δεν γίνονται μετρητά και δεν πωλούνται. Ένα γυμναστήριο μπορεί να τα σταματήσει όποτε θέλει: ο δωρεάν μήνας που έχεις ήδη κερδίσει μένει δικός σου, και οι προσκλήσεις που δεν χρησιμοποιήθηκαν παύουν. Αν δεν σου δώσουν έναν μήνα που κέρδισες, γράψε μας και ρωτάμε το γυμναστήριο.'),
 ('Your streak has no cash value and can’t be sold or passed on.', 'Το streak σου δεν εξαργυρώνεται σε χρήματα και δεν πωλείται ούτε μεταβιβάζεται.'),
 ('We can change the day a gym opens, and hide or close a gym.', 'Μπορούμε να αλλάξουμε την ημέρα που ανοίγει ένα γυμναστήριο, και να το κρύψουμε ή να το κλείσουμε.')],
[('Your photo and name', 'Η φωτογραφία και το όνομά σου'),
 ('They stay yours. You only let us store them and show them to other members the way the Privacy policy says, while you have an account.',
  'Παραμένουν δικά σου. Μας επιτρέπεις μόνο να τα αποθηκεύουμε και να τα δείχνουμε σε άλλα μέλη, όπως γράφει η Πολιτική απορρήτου, όσο έχεις λογαριασμό.')],
[('What we are responsible for', 'Για τι έχουμε ευθύνη'),
 ('We take reasonable care that the app works and is safe. We can’t promise that it always works, that someone is always live, or how a member behaves.',
  'Φροντίζουμε με εύλογη επιμέλεια η εφαρμογή να λειτουργεί και να είναι ασφαλής. Δεν μπορούμε να υποσχεθούμε ότι λειτουργεί πάντα, ότι υπάρχει πάντα κάποιος live ή πώς συμπεριφέρεται ένα μέλος.'),
 ('Each member is responsible for what they do. We are not responsible for what members do to each other, unless the law says we are.',
  'Κάθε μέλος έχει την ευθύνη για τις πράξεις του. Δεν ευθυνόμαστε για όσα κάνουν τα μέλη μεταξύ τους, εκτός αν ο νόμος ορίζει διαφορετικά.'),
 ('Nothing here limits our responsibility for intent or gross negligence, for harm to life, health or body that we caused, or any right the law gives you as a consumer.',
  'Τίποτα εδώ δεν περιορίζει την ευθύνη μας για δόλο ή βαριά αμέλεια, για βλάβη στη ζωή, την υγεία ή το σώμα που προκαλέσαμε εμείς, ούτε κάποιο δικαίωμα που σου δίνει ο νόμος ως καταναλωτή.')],
[('Leaving', 'Αποχώρηση'),
 ('You can delete your account any time: Profile, the three dots, Delete my account. Your weeks are deleted with it.',
  'Μπορείς να διαγράψεις τον λογαριασμό σου όποτε θέλεις: Profile, οι τρεις τελείες, Delete my account. Μαζί διαγράφονται οι εβδομάδες σου.'),
 ('If we stop SpotStreak, or stop it at your gym, we tell you in the app at least 30 days before.',
  'Αν σταματήσουμε το SpotStreak, ή το σταματήσουμε στο γυμναστήριό σου, σου το λέμε στην εφαρμογή τουλάχιστον 30 ημέρες πριν.')],
[('Changes to these terms', 'Αλλαγές στους όρους'),
 ('If we change something important, we tell you in the app at least 15 days before it applies, and why. If you don’t agree, you can delete your account before that day.',
  'Αν αλλάξουμε κάτι σημαντικό, σου το λέμε στην εφαρμογή τουλάχιστον 15 ημέρες πριν ισχύσει, και τον λόγο. Αν δεν συμφωνείς, μπορείς να διαγράψεις τον λογαριασμό σου πριν από εκείνη την ημέρα.')],
[('If we disagree', 'Αν διαφωνήσουμε'),
 (f'First {WRITE[0]}. Most things can be solved that way. Consumers in Greece can also ask the Consumer Ombudsman for help (synigoroskatanaloti.gr), free of charge.',
  f'Πρώτα {WRITE[1]}. Τα περισσότερα λύνονται έτσι. Οι καταναλωτές στην Ελλάδα μπορούν επίσης να ζητήσουν δωρεάν βοήθεια από τον Συνήγορο του Καταναλωτή (synigoroskatanaloti.gr).'),
 ('Greek law applies. If you live in another EU country, you also keep the protection that country’s law gives you, and you can go to court there.',
  'Ισχύει το ελληνικό δίκαιο. Αν ζεις σε άλλη χώρα της ΕΕ, διατηρείς και την προστασία που σου δίνει το δίκαιο εκείνης της χώρας, και μπορείς να προσφύγεις στα δικαστήριά της.'),
 ('These terms exist in English and Greek. If they differ, the Greek text applies.', 'Οι όροι υπάρχουν στα αγγλικά και στα ελληνικά. Αν διαφέρουν, ισχύει το ελληνικό κείμενο.')],
]

PRIVACY = [
[('In short', 'Με λίγα λόγια'), [
  ('Your photo is seen by members of your gym while you’re live, by people you did a spot with, and by the friend you came with.', 'Τη φωτογραφία σου τη βλέπουν μέλη του γυμναστηρίου σου όσο είσαι live, όσοι έκαναν spot μαζί σου, και ο φίλος με τον οποίο ήρθες.'),
  ('We check if you’re at your gym. We don’t save where you are.', 'Ελέγχουμε αν είσαι στο γυμναστήριό σου. Δεν αποθηκεύουμε πού βρίσκεσαι.'),
  ('Your gym sees only totals. No tracking, and we don’t sell your data.', 'Το γυμναστήριό σου βλέπει μόνο σύνολα. Χωρίς παρακολούθηση, και δεν πουλάμε τα δεδομένα σου.'),
  ('You can delete everything yourself, in the app.', 'Μπορείς να τα διαγράψεις όλα μόνος σου, μέσα στην εφαρμογή.')]],
[('Who is responsible', 'Ποιος είναι υπεύθυνος'), (WHO[0], WHO[1])],
[('What we keep, why, and for how long', 'Τι κρατάμε, γιατί και για πόσο'), {'rows': [
  (('What', 'Τι'), ('Why', 'Γιατί'), ('Until', 'Μέχρι')),
  (('Your email address. If you sign in with Google, also your name and profile picture link from Google', 'Το email σου. Αν συνδέεσαι με Google, και το όνομα και ο σύνδεσμος φωτογραφίας από τη Google'), ('To sign you in. Members never see your email or your Google picture. (Contract)', 'Για να συνδέεσαι. Τα μέλη δεν βλέπουν ποτέ το email ή τη φωτογραφία της Google. (Σύμβαση)'), ('You delete your account. If you never finished signing up, write to us and we delete it', 'Διαγράψεις τον λογαριασμό. Αν δεν τελείωσες την εγγραφή, γράψε μας και το σβήνουμε')),
  (('First name, photo and gym', 'Μικρό όνομα, φωτογραφία και γυμναστήριο'), ('So the person you meet can find you. (Contract)', 'Για να σε βρει το άτομο που θα συναντήσεις. (Σύμβαση)'), ('You delete your account, or change them', 'Διαγράψεις τον λογαριασμό ή τα αλλάξεις')),
  (('Year of birth', 'Έτος γέννησης'), ('To check that you’re 18 or older. Nobody else sees it. (Legitimate interest: keeping minors out)', 'Για να ελέγξουμε ότι είσαι 18 και πάνω. Δεν το βλέπει κανείς άλλος. (Έννομο συμφέρον: να μη μπαίνουν ανήλικοι)'), ('You delete your account', 'Διαγράψεις τον λογαριασμό')),
  (('Your spots: with whom, when, what kind, and which area of the gym', 'Τα spots σου: με ποιον, πότε, τι είδους και σε ποιο σημείο του γυμναστηρίου'), ('To count your weeks and show you your history. (Contract)', 'Για να μετράμε τις εβδομάδες σου και να βλέπεις το ιστορικό σου. (Σύμβαση)'), ('You delete your account. The other person keeps the spot, without your name', 'Διαγράψεις τον λογαριασμό. Στο άλλο άτομο μένει το spot, χωρίς το όνομά σου')),
  (('Your weeks, and who invited you', 'Οι εβδομάδες σου και ποιος σε προσκάλεσε'), ('To show you your streak, and tell you when your friend joins. (Contract)', 'Για να βλέπεις το streak σου και να μαθαίνεις πότε μπήκε ο φίλος σου. (Σύμβαση)'), ('You delete your account', 'Διαγράψεις τον λογαριασμό')),
  (('The colour of your top and the number on your screen, while someone comes to spot you', 'Το χρώμα που φοράς και ο αριθμός στην οθόνη σου, όσο έρχεται κάποιος να σου κάνει spot'), ('So the two of you find each other. Only that person sees the colour. (Contract)', 'Για να βρεθείτε. Το χρώμα το βλέπει μόνο αυτό το άτομο. (Σύμβαση)'), ('1 day', '1 ημέρα')),
  (('Your Add your spotter codes, and who joined with them', 'Οι κωδικοί σου από το Add your spotter και ποιος μπήκε με αυτούς'), ('To count that spot for both of you. (Contract)', 'Για να μετρήσει το spot και στους δύο. (Σύμβαση)'), ('60 days, or 2 days if nobody used the code', '60 ημέρες, ή 2 ημέρες αν δεν τον χρησιμοποίησε κανείς')),
  (('Whether you’re live, and when we last saw you at the gym', 'Αν είσαι live και πότε σε είδαμε τελευταία φορά στο γυμναστήριο'), ('To show members who can spot now. (Contract)', 'Για να βλέπουν τα μέλη ποιος μπορεί να κάνει spot τώρα. (Σύμβαση)'), ('You go off live, or leave', 'Κλείσεις το live ή φύγεις')),
  (('The free workouts you gave: when you sent them, when they were used and if the person joined', 'Οι δωρεάν προπονήσεις που έδωσες: πότε τις έστειλες, πότε χρησιμοποιήθηκαν και αν γράφτηκε το άτομο'), ('To give you one every 4 weeks and to show the gym how many came. The name you write goes only in the link, not to us. (Contract)', 'Για να σου δίνουμε μία κάθε 4 εβδομάδες και να δείχνουμε στο γυμναστήριο πόσοι ήρθαν. Το όνομα που γράφεις μπαίνει μόνο στο link, όχι σε εμάς. (Σύμβαση)'), ('You delete your account. The count stays, without your name.', 'Διαγράφεις τον λογαριασμό σου. Ο αριθμός μένει, χωρίς το όνομά σου.')),
  (('The free months you earned at your gym, and when they were given', 'Οι δωρεάν μήνες που κέρδισες στο γυμναστήριό σου και πότε δόθηκαν'), ('So your gym can give them to you once. (Contract)', 'Για να σου τους δώσει το γυμναστήριό σου μία φορά. (Σύμβαση)'), ('You delete your account. The count stays, without your name.', 'Διαγράφεις τον λογαριασμό σου. Ο αριθμός μένει, χωρίς το όνομά σου.')),
  (('If you are a coach of the gym: that you are one', 'Αν είσαι coach του γυμναστηρίου: ότι είσαι'), ('So members see the word Coach next to your name. (Contract)', 'Για να βλέπουν τα μέλη τη λέξη Coach δίπλα στο όνομά σου. (Σύμβαση)'), ('You stop being a coach, or delete your account', 'Σταματήσεις να είσαι coach ή διαγράψεις τον λογαριασμό')),
  (('Before your gym opens: your number in the list, and when you first opened the app from your home screen', 'Πριν ανοίξει το γυμναστήριό σου: ο αριθμός σου στη λίστα, και πότε άνοιξες πρώτη φορά την εφαρμογή από την αρχική σου οθόνη'), ('To fill the gym together. Everyone sees only totals. (Contract)', 'Για να γεμίσουμε μαζί το γυμναστήριο. Όλοι βλέπουν μόνο σύνολα. (Σύμβαση)'), ('You delete your account', 'Διαγράψεις τον λογαριασμό')),
  (('If you write to us, for example about your gym: what you wrote', 'Αν μας γράψεις, για παράδειγμα για το γυμναστήριό σου: όσα μας έγραψες'), ('To answer you. (Legitimate interest: answering messages)', 'Για να σου απαντήσουμε. (Έννομο συμφέρον: να απαντάμε σε μηνύματα)'), ('At most 3 months, or earlier if you ask', 'Το πολύ 3 μήνες, ή νωρίτερα αν το ζητήσεις')),
  (('If you say you’re coming: the day', 'Αν πεις ότι έρχεσαι: η ημέρα'), ('To show how many come. Others see only a number, and only from 5 people. (Contract)', 'Για να φαίνεται πόσοι έρχονται. Οι άλλοι βλέπουν μόνο αριθμό, και μόνο από 5 άτομα και πάνω. (Σύμβαση)'), ('You take it back, say it for another day, or delete your account', 'Το πάρεις πίσω, το πεις για άλλη ημέρα ή διαγράψεις τον λογαριασμό')),
  (('People you block', 'Όσοι μπλοκάρεις'), ('So you don’t see each other. (Contract)', 'Για να μη βλέπετε ο ένας τον άλλον. (Σύμβαση)'), ('You unblock them, or delete your account', 'Τους ξεμπλοκάρεις ή διαγράψεις τον λογαριασμό')),
  (('Spots you said yes to and didn’t come, as the other person told us', 'Spots στα οποία είπες ναι και δεν ήρθες, όπως μας το είπε ο άλλος'), ('So nobody waits for nothing. (Legitimate interest)', 'Για να μην περιμένει κανείς άδικα. (Έννομο συμφέρον)'), ('30 days', '30 ημέρες')),
  (('Reports you make, or that are made about you', 'Αναφορές που κάνεις ή που γίνονται για σένα'), ('To keep members safe and answer complaints. (Legitimate interest, and legal duty)', 'Για την ασφάλεια των μελών και για να απαντάμε σε παράπονα. (Έννομο συμφέρον και νομική υποχρέωση)'), ('12 months after we decide', '12 μήνες μετά την απόφαση')),
  (('If we close your account: first name, reason and a coded fingerprint of your email', 'Αν κλείσουμε τον λογαριασμό σου: μικρό όνομα, λόγος και κωδικοποιημένο αποτύπωμα του email'), ('So a closed account can’t start again. (Legitimate interest: safety)', 'Για να μην ξανανοίξει κλειστός λογαριασμός. (Έννομο συμφέρον: ασφάλεια)'), ('24 months', '24 μήνες')),
  (('What we did with your account as administrators, for example closing it', 'Τι κάναμε στον λογαριασμό σου ως διαχειριστές, για παράδειγμα αν τον κλείσαμε'), ('To be able to explain our decisions. (Legitimate interest)', 'Για να μπορούμε να εξηγήσουμε τις αποφάσεις μας. (Έννομο συμφέρον)'), ('12 months', '12 μήνες')),
  (('If you turn on notifications: your phone’s notification address, and each message we send', 'Αν ανοίξεις τις ειδοποιήσεις: η διεύθυνση ειδοποιήσεων του κινητού και κάθε μήνυμα που στέλνουμε'), ('To send them. (Your consent)', 'Για να τις στέλνουμε. (Η συγκατάθεσή σου)'), ('You turn them off. Messages: about 2 days', 'Τις κλείσεις. Τα μηνύματα: περίπου 2 ημέρες')),
  (('If your gym isn’t here yet: the name of the gym and the email you write', 'Αν το SpotStreak δεν είναι ακόμα στο γυμναστήριό σου: το όνομα του γυμναστηρίου και το email που γράφεις'), ('To tell the gym how many want it, never who, and to send you one email when it opens there. (Legitimate interest: choosing gyms. The email: your consent)', 'Για να πούμε στο γυμναστήριο πόσοι το θέλουν, ποτέ ποιοι, και να σου στείλουμε ένα email όταν ανοίξει εκεί. (Έννομο συμφέρον: επιλογή γυμναστηρίων. Το email: η συγκατάθεσή σου)'), ('30 days after that email, or 12 months, or earlier if you ask us', '30 μέρες μετά το email ή 12 μήνες, ή νωρίτερα αν μας το ζητήσεις')),
  (('When you leave that email: a coded mark of your internet address', 'Όταν αφήνεις αυτό το email: ένα κωδικοποιημένο ίχνος της διεύθυνσής σου στο διαδίκτυο'), ('To stop fake entries. (Legitimate interest: safety)', 'Για να σταματάμε ψεύτικες εγγραφές. (Έννομο συμφέρον: ασφάλεια)'), ('Up to 2 days', 'Έως 2 μέρες')),
 ]},
 ('If you scan the QR of your gym inside the app, the camera is used only to read it. The picture never leaves your phone and isn’t saved.', 'Αν σκανάρεις το QR του γυμναστηρίου σου μέσα από την εφαρμογή, η κάμερα χρησιμοποιείται μόνο για να το διαβάσει. Η εικόνα δεν φεύγει από το κινητό σου και δεν αποθηκεύεται.'),
 ('When you choose a photo, your phone checks that it shows one clear face. This happens on your phone. It doesn’t recognise who you are, and nothing about your face is measured or saved. A person also looks at new photos.', 'Όταν διαλέγεις φωτογραφία, το κινητό σου ελέγχει ότι δείχνει καθαρά ένα πρόσωπο. Αυτό γίνεται μέσα στο κινητό σου. Δεν αναγνωρίζει ποιος είσαι, και τίποτα από το πρόσωπό σου δεν μετριέται ούτε αποθηκεύεται. Τις νέες φωτογραφίες τις βλέπει και άνθρωπος.'),
 ('Without a name, photo, gym and year of birth we can’t give you an account. Everything else is your choice.', 'Χωρίς όνομα, φωτογραφία, γυμναστήριο και έτος γέννησης δεν μπορούμε να σου δώσουμε λογαριασμό. Όλα τα άλλα είναι επιλογή σου.')],
[('Your location', 'Η τοποθεσία σου'),
 ('Your phone asks you first. While the app is open and you use it to spot, it sends your position so we can check whether you’re at your gym. We compare the two and drop it right away. We don’t save your position and we don’t follow you when the app is closed. You can take the permission back in your phone’s settings, but then you can’t go live.',
  'Το κινητό σου σε ρωτάει πρώτα. Όσο η εφαρμογή είναι ανοιχτή και τη χρησιμοποιείς για spot, στέλνει τη θέση σου για να ελέγξουμε αν είσαι στο γυμναστήριό σου. Τη συγκρίνουμε και τη σβήνουμε αμέσως. Δεν αποθηκεύουμε τη θέση σου και δεν σε παρακολουθούμε όταν η εφαρμογή είναι κλειστή. Μπορείς να πάρεις πίσω την άδεια από τις ρυθμίσεις του κινητού, αλλά τότε δεν μπορείς να βγεις live.')],
[('Who sees you', 'Ποιος σε βλέπει'), [
  ('Members of your gym, while you’re live: first name, photo, number of spots, people you helped and your weeks.', 'Μέλη του γυμναστηρίου σου, όσο είσαι live: μικρό όνομα, φωτογραφία, αριθμός spots, πόσους βοήθησες και οι εβδομάδες σου.'),
  ('People you did a spot with: the same, also later.', 'Όσοι έκαναν spot μαζί σου: τα ίδια, και αργότερα.'),
  ('One person, for one spot: which area of the gym you’re in and the colour of your top.', 'Ένα άτομο, για ένα spot: σε ποιο σημείο του γυμναστηρίου είσαι και τι χρώμα φοράς.'),
  ('A friend you invited: your first name when you join. And the friend who invited you sees yours.', 'Όποιος σε προσκάλεσε: το μικρό σου όνομα όταν μπεις. Και εσύ βλέπεις το δικό του.'),
  ('Someone who scans your Add your spotter code or opens its link: your first name, before they join. It works for one person, for 24 hours.', 'Όποιος σκανάρει τον κωδικό σου από το Add your spotter ή ανοίγει το link του: το μικρό σου όνομα, πριν γραφτεί. Ισχύει για ένα άτομο και για 24 ώρες.'),
  ('The person who runs SpotStreak: your name, email, photo, gym, number of spots and reports, but only to run the service, check a report or answer you.', 'Όποιος διαχειρίζεται το SpotStreak: όνομα, email, φωτογραφία, γυμναστήριο, αριθμό spots και αναφορές, αλλά μόνο για να λειτουργεί η υπηρεσία, να ελέγξει μια αναφορά ή να σου απαντήσει.'),
  ('Your gym: only totals, such as how many use SpotStreak or asked for it. The front desk sees your first name and photo only when you show them a free month.', 'Το γυμναστήριό σου: μόνο σύνολα, όπως πόσοι χρησιμοποιούν το SpotStreak ή το ζήτησαν. Η ρεσεψιόν βλέπει το μικρό σου όνομα και τη φωτογραφία σου μόνο όταν της δείξεις έναν δωρεάν μήνα.'),
  ('Someone you give a free workout to: your first name and your gym, on the page of the invitation.', 'Όποιος παίρνει από σένα μια δωρεάν προπόνηση: το μικρό σου όνομα και το γυμναστήριό σου, στη σελίδα της πρόσκλησης.')]],
[('Companies that help us', 'Εταιρείες που μας βοηθούν'), [
  ('Supabase: the database, photos and sign-in. The data is stored in Frankfurt, Germany.', 'Supabase: βάση δεδομένων, φωτογραφίες και σύνδεση. Τα δεδομένα βρίσκονται στη Φρανκφούρτη, στη Γερμανία.'),
  ('Google: signs you in, if you choose Google.', 'Google: για τη σύνδεσή σου, αν διαλέξεις Google.'),
  ('Cloudflare and Google (Gmail): receive the emails you write to us.', 'Cloudflare και Google (Gmail): λαμβάνουν τα email που μας στέλνεις.'),
  ('Meta (Instagram): carries the messages you send us there, under its own terms.', 'Meta (Instagram): μεταφέρει τα μηνύματα που μας στέλνεις εκεί, με τους δικούς της όρους.'),
  ('Resend: sends the email with your sign-in code, if you choose email, and the one that says your gym opened. It sees your email address and that message.', 'Resend: στέλνει το email με τον κωδικό σύνδεσης, αν διαλέξεις email, και εκείνο που λέει ότι άνοιξε στο γυμναστήριό σου. Βλέπει τη διεύθυνσή σου και αυτό το μήνυμα.'),
  ('Cloudflare: delivers the app’s pages, so it sees your internet address. At our old address, GitHub does this.', 'Cloudflare: στέλνει τις σελίδες της εφαρμογής, άρα βλέπει τη διεύθυνσή σου στο διαδίκτυο. Στην παλιά μας διεύθυνση το κάνει το GitHub.'),
  ('The notification service of your phone or browser (Google, Apple, Mozilla or Microsoft): passes on messages it can’t read.', 'Η υπηρεσία ειδοποιήσεων του κινητού ή του browser σου (Google, Apple, Mozilla ή Microsoft): μεταφέρει μηνύματα που δεν μπορεί να διαβάσει.')],
 ('Some of these companies are in the United States or can work with data from there. When that happens, the transfer must rely on the protection EU law asks for, such as an EU decision that the country or company is safe, or the EU’s standard contract clauses.',
  'Κάποιες από αυτές τις εταιρείες βρίσκονται στις ΗΠΑ ή μπορούν να επεξεργαστούν δεδομένα από εκεί. Τότε η μεταφορά πρέπει να στηρίζεται στην προστασία που ζητάει το δίκαιο της ΕΕ, όπως μια απόφαση της ΕΕ ότι η χώρα ή η εταιρεία είναι ασφαλής, ή οι τυποποιημένες συμβατικές ρήτρες της ΕΕ.'),
 ('We also give data to the police or a court when the law obliges us.', 'Δίνουμε επίσης δεδομένα στην αστυνομία ή σε δικαστήριο όταν μας υποχρεώνει ο νόμος.')],
[('On your phone', 'Στο κινητό σου'),
 ('We keep your sign-in, a few settings and the last screen on your phone, so the app opens right away and works. No tracking cookies and no advertising codes.',
  'Κρατάμε στο κινητό σου τη σύνδεσή σου, λίγες ρυθμίσεις και την τελευταία οθόνη, για να ανοίγει αμέσως η εφαρμογή και να λειτουργεί. Χωρίς cookies παρακολούθησης και χωρίς διαφημιστικούς κωδικούς.')],
[('Your rights', 'Τα δικαιώματά σου'),
 (f'You can ask us for a copy of your data, to correct it, delete it, limit how we use it, or give it to you in a file you can take elsewhere. You can object when we rely on legitimate interest. You can take back a consent at any time, and what we did before stays lawful. To do any of this, {WRITE[0]}. We answer within one month, free of charge.',
  f'Μπορείς να μας ζητήσεις αντίγραφο των δεδομένων σου, να τα διορθώσουμε, να τα διαγράψουμε, να περιορίσουμε τη χρήση τους ή να σου τα δώσουμε σε αρχείο που μπορείς να πάρεις αλλού. Μπορείς να αντιταχθείς όταν στηριζόμαστε σε έννομο συμφέρον. Μπορείς να πάρεις πίσω μια συγκατάθεση όποτε θέλεις, και ό,τι έγινε πριν παραμένει νόμιμο. Για όλα αυτά, {WRITE[1]}. Απαντάμε μέσα σε έναν μήνα, δωρεάν.'),
 ('You can also complain to the data protection authority of your country. In Greece: Hellenic Data Protection Authority, Kifisias 1-3, 115 23 Athens, dpa.gr.',
  'Μπορείς επίσης να κάνεις καταγγελία στην αρχή προστασίας δεδομένων της χώρας σου. Στην Ελλάδα: Αρχή Προστασίας Δεδομένων Προσωπικού Χαρακτήρα, Κηφισίας 1-3, 115 23 Αθήνα, dpa.gr.'),
 ('A computer never closes your account. Only live can stop by itself, in the two cases the Terms describe, and a person looks at it if you ask.', 'Κανένας υπολογιστής δεν κλείνει τον λογαριασμό σου. Μόνο το live μπορεί να σταματήσει αυτόματα, στις δύο περιπτώσεις που γράφουν οι Όροι, και το ξανακοιτάει άνθρωπος αν το ζητήσεις.')],
[('Deleting your account', 'Διαγραφή λογαριασμού'),
 ('In the app: Profile, the three dots, Delete my account. Your profile, photo and weeks are deleted right away. Copies we keep for safety disappear within a few weeks.',
  'Στην εφαρμογή: Profile, οι τρεις τελείες, Delete my account. Το προφίλ, η φωτογραφία και οι εβδομάδες σου διαγράφονται αμέσως. Τα αντίγραφα ασφαλείας σβήνονται μέσα σε λίγες εβδομάδες.')],
[('Age', 'Ηλικία'), ('SpotStreak is only for people aged 18 or older. If we learn that someone is younger, we delete the account.', 'Το SpotStreak είναι μόνο για άτομα 18 ετών και πάνω. Αν μάθουμε ότι κάποιος είναι μικρότερος, διαγράφουμε τον λογαριασμό.')],
[('Changes', 'Αλλαγές'), ('If we change something important here, we tell you in the app before it applies.', 'Αν αλλάξουμε κάτι σημαντικό εδώ, σου το λέμε στην εφαρμογή πριν ισχύσει.')],
]

AMB = [
[('Who can be one', 'Ποιος μπορεί'), ('Members aged 18 or older whom SpotStreak invites. These terms are between you and the person responsible for SpotStreak:', 'Μέλη από 18 ετών που προσκαλεί το SpotStreak. Οι όροι ισχύουν ανάμεσα σε σένα και τον υπεύθυνο του SpotStreak:'), (WHO[0], WHO[1])],
[('What you do', 'Τι κάνεις'), ('You tell people at your gym about SpotStreak and send them your link. You choose when and how. You are not our employee and you don’t sign anything in our name.', 'Μιλάς για το SpotStreak στο γυμναστήριό σου και στέλνεις το link σου. Διαλέγεις εσύ πότε και πώς. Δεν είσαι υπάλληλός μας και δεν υπογράφεις τίποτα για λογαριασμό μας.')],
[('Who counts for you', 'Ποιος μετράει για σένα'), [
  ('Someone new who joins with your link, once they add their photo.', 'Κάποιος καινούριος που μπαίνει με το link σου, αφού βάλει τη φωτογραφία του.'),
  ('Friends that your people invite, if your offer in the app says so.', 'Οι φίλοι που προσκαλούν τα άτομά σου, αν το γράφει η προσφορά σου στην εφαρμογή.'),
  ('Each person counts for one ambassador only. Your own purchases don’t count.', 'Κάθε άτομο μετράει για έναν μόνο ambassador. Οι δικές σου αγορές δεν μετράνε.')]],
[('What you earn', 'Τι κερδίζεις'),
 ('You get a percentage of the commission that shops pay us when your people use a discount, for a number of months from the day each person joins. Your percentage and months are in your offer in the app.', 'Παίρνεις ποσοστό από την προμήθεια που μας πληρώνουν τα καταστήματα όταν τα άτομά σου χρησιμοποιούν έκπτωση, για ορισμένους μήνες από την ημέρα που μπήκε το καθένα. Το ποσοστό και οι μήνες σου είναι στην προσφορά σου στην εφαρμογή.'),
 ('Example: someone pays 40€, the shop pays us 10%, so 4€. With 25% you earn 1€.', 'Παράδειγμα: κάποιος πληρώνει 40€, το κατάστημα μας δίνει 10%, δηλαδή 4€. Με 25% κερδίζεις 1€.'),
 ('You never earn for sign-ups, and you never pay anything.', 'Δεν κερδίζεις ποτέ για εγγραφές, και δεν πληρώνεις ποτέ τίποτα.')],
[('When you get paid', 'Πότε πληρώνεσαι'), [
  ('Waiting: until the return period in the app is over and the shop has paid us. A returned purchase earns nothing.', 'Waiting: μέχρι να περάσει ο χρόνος επιστροφών που γράφει η εφαρμογή και να μας πληρώσει το κατάστημα. Μια αγορά που επιστράφηκε δεν δίνει τίποτα.'),
  ('Ready: we pay you within 30 days, once you reach the smallest payout in the app. Less than that stays for the next time.', 'Ready: σε πληρώνουμε μέσα σε 30 ημέρες, όταν φτάσεις το ελάχιστο ποσό που γράφει η εφαρμογή. Το μικρότερο ποσό μένει για την επόμενη φορά.'),
  ('When you stop, we pay everything that is ready, even if it is less.', 'Όταν σταματήσεις, πληρώνουμε ό,τι είναι ready, ακόμα κι αν είναι λιγότερο.')],
 ('You can see every amount in the app. If something looks wrong, tell us within 60 days and we check it together.', 'Βλέπεις κάθε ποσό στην εφαρμογή. Αν κάτι σου φαίνεται λάθος, πες το μας μέσα σε 60 ημέρες και το ελέγχουμε μαζί.')],
[('Tax', 'Φόροι'), ('What you earn is income. You declare it, and you give us the receipt or document the law asks for before we pay. If you’re not sure, ask an accountant.', 'Ό,τι κερδίζεις είναι εισόδημα. Το δηλώνεις εσύ, και μας δίνεις την απόδειξη ή το παραστατικό που ζητάει ο νόμος πριν πληρώσουμε. Αν δεν είσαι σίγουρος, ρώτα λογιστή.')],
[('Play fair', 'Τίμιο παιχνίδι'), [
  ('Say that you earn from it when you recommend SpotStreak or share your link in public.', 'Όταν προτείνεις το SpotStreak ή μοιράζεσαι το link σου δημόσια, λες ότι κερδίζεις από αυτό.'),
  ('No spam, no fake accounts, no made-up purchases, and no promises that SpotStreak doesn’t make.', 'Όχι spam, όχι ψεύτικοι λογαριασμοί, όχι ψεύτικες αγορές, και όχι υποσχέσεις που δεν δίνει το SpotStreak.'),
  ('Don’t say that the gym runs or supports SpotStreak. Follow the rules of the gym.', 'Μη λες ότι το γυμναστήριο διαχειρίζεται ή υποστηρίζει το SpotStreak. Τήρησε τους κανόνες του γυμναστηρίου.'),
  ('Don’t pay for ads with the name SpotStreak without asking us.', 'Μην πληρώνεις διαφημίσεις με το όνομα SpotStreak χωρίς να μας ρωτήσεις.')]],
[('Changes and ending', 'Αλλαγές και λήξη'),
 ('You can stop any time. We can end it with 15 days’ notice, or at once if you break these terms.', 'Μπορείς να σταματήσεις όποτε θέλεις. Εμείς μπορούμε να το λήξουμε με προειδοποίηση 15 ημερών, ή αμέσως αν παραβιάσεις αυτούς τους όρους.'),
 ('We tell you at least 15 days before we lower your percentage or months. A change never touches what you already earned.', 'Σε ενημερώνουμε τουλάχιστον 15 ημέρες πριν μειώσουμε το ποσοστό ή τους μήνες σου. Καμία αλλαγή δεν αγγίζει ό,τι έχεις ήδη κερδίσει.'),
 ('After it ends, new purchases don’t count. Money that is waiting is still paid when it becomes ready, unless it comes from fraud.', 'Μετά τη λήξη, οι νέες αγορές δεν μετράνε. Τα χρήματα που είναι σε αναμονή πληρώνονται κανονικά όταν γίνουν ready, εκτός αν προέρχονται από απάτη.')],
[('Everything else', 'Όλα τα άλλα'), ('The <a href="terms.html">Terms</a> and the <a href="privacy.html">Privacy policy</a> apply too. Greek law applies. If the English and Greek texts differ, the Greek one applies.', 'Ισχύουν και οι <a href="terms-el.html">Όροι χρήσης</a> και η <a href="privacy-el.html">Πολιτική απορρήτου</a>. Ισχύει το ελληνικό δίκαιο. Αν το αγγλικό και το ελληνικό κείμενο διαφέρουν, ισχύει το ελληνικό.')],
]

CSS = 'body{margin:0;background:#08090b;color:#e9eaf0;font:17px/1.55 Figtree,system-ui,sans-serif}main{max-width:660px;margin:auto;padding:22px 20px 60px}h1{font-size:32px;letter-spacing:-.03em;line-height:1.15;margin:22px 0 4px}h2{font-size:20px;line-height:1.25;margin:32px 0 4px}p,li,dd{color:#c3c6d3}p{margin:8px 0}a{color:#ffa03d}ul{padding-left:20px;margin:8px 0}li{margin:5px 0}nav{display:flex;justify-content:space-between;gap:16px}nav a{padding:10px 0}.t{border-top:1px solid #ffffff1f;padding:12px 0}.t b{display:block}.t p{margin:3px 0;font-size:16px}.t i{font-style:normal;color:#9a9db0}@font-face{font-family:Figtree;src:url(figtree.woff2);font-weight:300 900}'
def block(b, k):
    if isinstance(b, tuple): return f'<p>{b[k]}</p>'
    if isinstance(b, list): return '<ul>' + ''.join(f'<li>{x[k]}</li>' for x in b) + '</ul>'
    until = b['rows'][0][2][k]
    return ''.join(f'<div class="t"><b>{a[k]}</b><p>{w[k]}</p><p><i>{until}:</i> {u[k][0].lower() + u[k][1:]}</p></div>' for a, w, u in b['rows'][1:])
def page(name, title, parts, k):
    draft = ['Final text. It takes effect when the name of the person responsible is filled in below.', 'Τελικό κείμενο. Ισχύει μόλις συμπληρωθεί παρακάτω το όνομα του υπευθύνου.'][k]
    date = f'<p>{DATE[k]}{"" if READY else ". " + draft}</p>'
    other = f'<a href="{name}{"-el" if k == 0 else ""}.html" hreflang="{["el", "en"][k]}">{["Ελληνικά", "English"][k]}</a>'
    body = ''.join(f'<h2>{p[0][k]}</h2>' + ''.join(block(b, k) for b in p[1:]) for p in parts)
    open(f'{name}{"-el" if k else ""}.html', 'w').write(f'<!DOCTYPE html>\n<html lang="{["en", "el"][k]}"><head><meta charset="utf-8"><title>{title[k]} · SpotStreak</title><meta name="viewport" content="width=device-width,initial-scale=1"><link rel="icon" href="icons/icon-192.png"><style>{CSS}</style></head><body><main><nav><a href="./">SpotStreak</a>{other}</nav><h1>{title[k]}</h1>{date}{body}</main></body></html>\n')
for k in (0, 1):
    page('terms', ('Terms', 'Όροι χρήσης'), TERMS, k)
    page('privacy', ('Privacy policy', 'Πολιτική απορρήτου'), PRIVACY, k)
    page('ambassador', ('Ambassador terms', 'Όροι ambassador'), AMB, k)
