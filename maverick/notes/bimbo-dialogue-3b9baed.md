# Bimbo dialogue review

Original playtest copy from [3b9baed](https://github.com/NanoCats/MaverickStation/tree/3b9baedee972d6c41ef139f21483c1bdd3c3a0ab/modular_~maverick/code/modules/bimbo). Use the filename and line number when suggesting a replacement. Brackets stand for live character or item details. Multiple entries on one line are usually alternatives.

Start with the twelve stages and wake-up box. The rest groups lines by the system that displays them. The last section lists the accent vocabulary. Some older lines, including the recurring attack, are dormant.

[Wake-up box](#wake-from-overwrite) · [Thoughts](#bimbo_componentdm) · [Mood](#bimbo_mooddm) · [Accent](#accent-vocabulary)

## bimbo_onset.dm

### Stage 1

- **53** The air tastes faintly of strawberry. You swallow. The taste gets stronger.
- **54** You catch yourself smiling. You stop. A second later the corners of your mouth start creeping up again.
- **55** A little shiver runs down your back. Another follows exactly the same path, slow enough to count the vertebrae.

### Stage 2

- **59** You ought to get to Medbay. It takes a disturbing amount of effort to hold on to that perfectly sensible thought.

### Stage 3

- **62** You slip a finger inside the collar of your [uniform.name]. It fit just fine a minute ago.
- **62** The air feels cool against your skin. Why are you so warm?

### Stage 4

- **107** A shiver works its way up your spine.
- **118** The sudden weight of a pair of breasts tips you forward. Firm, perfectly round implants. Where the hell did those come from?
- **120** Your breasts lift and firm up, settling into matching curves with the unmistakable feel of implants.
- **122** Your breasts swell into two impossibly neat curves. They feel firm and unmistakably artificial.
- **124** Bwoing. [message]
- **125** [holder]'s figure takes on a high, conspicuously rounded silhouette.

### Stage 5

- **157** You shift your weight to steady yourself.
- **167** Your balance shifts. One glance over your shoulder confirms it. You've acquired a distinctly artificial rear.
- **169** Your rear firms up and lifts into a sculpted curve. You can feel the difference just standing still.
- **171** Your rear rounds out, full and firm as a pair of implants. Your weight settles on one hip.
- **173** Bwoom. [message]
- **174** [holder] shifts [holder.p_their()] stance as [holder.p_their()] hips round out.

### Stage 6

- **69** [holder] flushes to the tips of [holder.p_their()] ears.
- **69** For one awful second you're sure everybody's looking. You sneak a glance around to see if anybody actually is.

### Stage 7

- **73** You try to work out what could possibly have done this. Halfway through the list you catch yourself picking out a dress.
- **74** Something is terribly wrong. So why does the thought of having it fixed suddenly seem like such a waste?

### Stage 8

- **79** Name. Rank. [job_title]. See? Easy. Now where did you put your lip gloss?
- **79** You write your name in the air with one finger. Since when do you finish it with a little heart?

### Stage 9

- **81** You try to explain what's happening. You get as far as taking a breath before a ridiculous little giggle slips out.

### Stage 10

- **86** [holder] presses [holder.p_their()] lips together, leaving a perfect glossy pout.
- **86** Your lips feel fuller. You blot the thick, glossy colour on the back of your hand. Huh. Not a mark.

### Stage 11

- **88** You were going to call somebody. Oh, right! You wanted a second opinion on the outfit.
- **88** Okay, focus. You can totally fix this. You just need to remember what you wanted to fix.

### Stage 12

- **90** A pink shimmer runs over [holder] from head to toe.
- **90** Everything hits at once. Your knees give. For one brilliant, dizzy second you feel absolutely perfect.

## bimbo_body.dm

### Enforce size floor

- **29** Your chest feels a little heavier. You straighten your shoulders.
- **36** [holder]'s hips round out, a little curvier than a moment ago.
- **37** Your hips feel heavier[holder.w_uniform ? ", and your clothes hug them tighter" : ""].

### Apply lipstick

- **61** [holder]'s lips shimmer as a fresh coat of glossy lipstick appears on them.
- **62** Your lips tingle as a fresh coat of lipstick blooms across them.

### Makeover step

- **75** [holder]'s hair shimmers and turns a glossy new shade.
- **76** Your scalp tingles as your hair changes color.
- **88** [holder]'s figure softens and reshapes into a curvier silhouette.
- **89** Your whole body tingles as your figure softens and curves.

### Reality overwrite

- **116** Reality hiccups around [holder] in a flash of pink, and [holder.p_they()] crumple[holder.p_s()] in a giggly heap!
- **117** The world goes pink. Then it goes out.

### Wake from overwrite

- **129** Reality Overwrite
- **130** You are a Bimbo!
- **131** You smooth your outfit and check your reflection. Still gorgeous. Obviously.
- **131** You blink twice. Ugh. The floor. You hope somebody got your good side.
- **132** You've always looked this way. Your ID has always said Slut. Whoever took your staff photo knew exactly what they were doing.
- **135** You're still the [job_title]. Same qualifications, same responsibilities, same access.
- **137** LustWish pays you a talent retainer on top of your regular pay.
- **138** Long instructions are a pain. Give yourself a second with unfamiliar consoles. A cute outfit does wonders for your mood.
- **140** Permanent. Your character has no memory of a different life.
- **142** Pentacamphor clears the added haze. Your outfit, job title and access stay as they are.

### Bimbo hit

- **389** [target] blinks, then breaks into a bubbly, airheaded giggle.
- **390** Your head feels light and bubbly.

## bimbo_component.dm

### Refresh

- **130** Your thoughts go even softer and fuzzier.
- **132** Your head feels a little clearer.

### Check cure

- **181** Your thoughts settle back into place.

### Check climax

- **199** Your head clears up, at least for a little while.

### Handle arousal

- **229** It's sooo hard to think straight like this.
- **229** Everything feels warm and fuzzy and distracting.
- **229** Thinking is for people who aren't this cute.
- **229** Your head is, like, totally empty except for one thing.

### Update heat

- **246** You're getting all hot and sweaty.
- **246** A bead of sweat rolls down your neck.
- **246** Is it warm in here, or is it just you?
- **246** Your skin is all flushed and shiny. Everyone can totally tell.
- **246** You squirm in place. It's sooo obvious what you want.

### Try lose focus

- **258** Wait, what was I doing?
- **258** Um... what was this for again?
- **258** You totally lose your train of thought.
- **258** That was, like, way too many steps. Bored now.
- **258** Your hands stop. Your brain left a while ago.
- **258** Ugh, work is for people with smart brains.

### Try get distracted

- **289** You catch yourself staring at [shiny]. Um, what were you doing?
- **292** stops to admire [holder.p_them()]self in the [shiny].
- **295** gets distracted by the [shiny].
- **296** Ooh, pretty!

### On examine

- **325** [holder.p_They()] [holder.p_have()] a cute, dreamy look about [holder.p_them()].
- **327** [holder.p_They()] [holder.p_have()] a sweet, carefree smile.
- **329** [holder.p_They()] look[holder.p_s()] bubbly, glossy and happily distracted.
- **331** [holder.p_They()] positively glow[holder.p_es()] with ditzy, giggly charm.
- **334** A flawless coat of gloss catches the light on [holder.p_their()] full lips.
- **341** You feel someone's eyes on you, and you kind of like it.

### On lewd interaction

- **388** It feels too good...
- **390** You feel so helpless...

### Shake off hypnosis

- **405** Your mindshield implant hums, and the voice in your head finally fades.

### Bimbo heat

- **413** Hot and Bothered
- **414** You're all warm and flustered, and it's making it really hard to think. Maybe you should take care of that.

### Try invasive thought

- **433** You feel a bit hot.
- **434** Your mind keeps wandering somewhere naughty.
- **435** You feel totally in the mood.
- **436** Someone cute would really make your day right now.
- **437** You wonder if anyone's checking you out. You kinda hope so.
- **438** Your outfit could totally be shorter. Just saying.
- **439** You catch yourself arching your back for no reason. Oops.
- **440** Being stared at feels sooo nice. Is someone staring? Please?
- **441** You forgot what you were thinking about, but it was probably about being touched.
- **442** You're, like, really pretty. Somebody should tell you. Out loud. A lot.
- **445** You could charge admission for a view like this.
- **446** You're trying to remember the combination to your locker. All you've got is somebody's phone number.
- **447** You'd kill for a full-length mirror. And, like, five uninterrupted minutes.
- **448** You catch yourself practising your autograph. The little heart stays.
- **449** You know exactly how to make an entrance. It's remembering what you came in for that takes work.
- **450** You wonder if you could claim a new pair of heels as a business expense.
- **451** You like the idea of being someone's type. You like the idea of being everybody's type even better.

### Notice detail

- **460** You check your reflection in the nearest shiny surface. Still got it.
- **460** You put a hand on one hip without thinking. It's practically your signature.
- **463** Worth every credit.
- **463** You still have the clinic's number somewhere. Just in case.
- **463** You're pretty sure they're still under warranty.
- **466** A little tilt of the chin. There you are.
- **466** You try your serious work face. Cute.
- **469** You turn just enough to give them your good side. Both sides are your good side.
- **471** You could pick that shade out of a lineup at fifty paces.
- **473** You can already hear the click those would make on the tiles.
- **475** You mentally rearrange your entire wardrobe around that dress.
- **475** Oh, you have the perfect shoes for that.
- **479** Best ID photo on the station. Six takes, and you went with the first.
- **481** You recognize that smile. You two are going to get along.

## bimbo_cripples.dm

### Try compulsion

- **32** [lure] is sooo cute... you just have to get closer.
- **32** Your feet carry you toward [lure] all on their own.

### Walk to mirror

- **64** Ooh, a mirror! You just need one little look.
- **64** You totally have to check your makeup in [mirror].

### Admire mirror

- **112** admiring yourself...
- **114** [holder] stops in front of [mirror] and gazes at [holder.p_them()]self, lost in it.
- **115** You stop and look. And look. And look.
- **122** You look sooo good. Like, wow.
- **122** Okay, yeah. You'd totally do you.
- **122** Lips: perfect. Hair: perfect. Everything: perfect.
- **122** You blow yourself a kiss. Hot.
- **122** You practice your pout. Fifteen times. For science.
- **122** You look like someone's favorite toy. Good.

### Check console

- **209** Hang on. Which tab was it under again?
- **209** You almost have it. Give yourself a second.
- **209** Who puts the back button THERE?

### Bimbo buttons

- **222** Confused (Bimbo)
- **223** How am I supposed to use this stupid thing?

### On damaged

- **237** The pain snaps you out of the pink haze!

## bimbo_mood.dm

### Bimbo attention

- **94** Ooh, somebody's paying attention to me!

### Bimbo mirror

- **99** I look sooo good.

### Bimbo cute outfit

- **104** This outfit is super cute.

### Bimbo seamless heels

- **108** These heels fit like they were made for me.

### Bimbo ugly outfit

- **112** I'm sure it's very practical. I hate it.

### Bimbo bliss

- **117** I was upset about something a minute ago. It seemed really important at the time.

### Bimbo pulse

- **121** Everything is so pink and fuzzy and nice!

## bimbo_hardcore.dm

### Count overwrite

- **17** Something about you feels... loose. Like one more push of pink and you'll stay this way forever. Like, permanently permanently.

### Bimbo hardcore

- **22** Total Bimbofication
- **23** The patient's personality has been overwritten by something pink, giggly and very sure of itself. No known treatment.
- **24** total bimbofication

### On gain

- **49** Reality Overwrite is now permanent.

### Bimbonium

- **68** Bimbonium pill
- **69** A glittery pink pill shaped like a little heart. LustWish warns not to take more than one.
- **76** LustWish Bimbonium pills
- **77** A pink bottle of pink pills. The label says \"Take ONE. Results may be permanent. Like, totally.\"

### Reslut new id

- **101** [card] shimmers. Huh. It says Slut. Like, obviously.

### Payday

- **132** LustWish: Talent Retainer
- **133** LustWish Talent Retainer: [BIMBO_RETAINER] [MONEY_SYMBOL] deposited. Thanks for being so easy on the eyes!

## bimbo_quirk.dm

### Bimbo

- **2** Bimbo
- **3** Requires Bimbofication enabled. You talk like a total airhead, lose your train of thought and look fabulous doing it. Your figure has a minimum size and your lipstick never comes off.
- **6** Your thoughts go all soft and fuzzy.
- **7** Your head feels clear and sharp again.
- **8** Patient shows a short attention span and poor recall of long words. Responds well to compliments.

### Add unique

- **66** in your bag
- **68** in your hands
- **70** at your feet

### Post add

- **75** Your LustWish gift box is [kit_spot]. Cute!

### Bimbo starter kit

- **89** LustWish gift box
- **90** A little box with a heart-shaped LustWish sticker on the lid. It rattles.

### Check bimbo selection

- **170** Bimbo requires Bimbofication enabled. Your quirk points have been recalculated.

### Give quirk

- **182** Enable Bimbofication in your preferences before choosing Bimbo.

## bimbo_records.dm

### Update contract

- **56** LustWish talent contract on file. Concurrent departmental employment approved.

## bimbo_brainmelt.dm

### Bimbo brainmelt

- **14** Brainmelted
- **15** Your brain is, like, totally fried from that weird beam...

### On apply

- **27** Your brain melts into warm pink goo. Hehe. Whoops.

### On remove

- **32** The pink fog thins a little. You can sort of think again.

### Tick

- **44** [owner] giggles and stumbles over [owner.p_their()] own feet.
- **45** Whoopsie! Your feet just kind of stop working.

## bimbo_makeover.dm

### Bimbo

- **4** Glossy latex and very little of it. It used to be a much more sensible piece of clothing.
- **14** collar
- **15** A glossy black collar with a purple heart-shaped tag. It doesn't seem to have a clasp anymore.

### Initialize

- **24** [initial(name)] - [tagname]

### Bimbo

- **32** pink high heels
- **33** Tall, glossy and pink. They used to be a much more sensible pair of shoes.

## bimbo_smite.dm

### Bimbofication

- **7** Bimbofication

### Configure

- **13** How far should it go?
- **13** Reality Overwrite
- **13** Max Intensity Only
- **16** Reality Overwrite

### Effect

- **21** Only humans can be bimbofied.
- **24** [key_name_admin(victim)] has the Bimbofication pref turned off. Nothing happened.
- **40** A wave of pink washes through your head, and every thought you had floats right out of it!

## bimbo_ray.dm

### Bimbo ray

- **2** LustWish THOT Accelerator
- **3** A death squad pulse rifle lovingly refurbished by LustWish in glossy white and aggressively slutty pink. Its original emitters have been replaced with proprietary bimbofication technology.

### Examine

- **33** Use it in hand to change its settings.

### Ui act

- **73** Pick a hair color.
- **81** Pick a lipstick color.

### Try fire gun

- **100** [user] points [src] at [user.p_them()]self and pulls the trigger!
- **101** You point [src] at yourself and pull the trigger!

### Bimbo ray

- **121** bimbo
- **128** brain-melt pulse

### On hit

- **148** A pink tingle washes over you and fades.
- **165** Pink floods your vision and your thoughts go all soft and fuzzy!
- **166** A warm, giggly tingle melts through your head!
- **167** Your brain goes pleasantly blank for a second. What were you doing?
- **168** A rush of pink warmth spreads all through your body!

## bimbo_restyle.dm

### Bimbo restyle

- **10** Makeover
- **11** Pick a color scheme and give everything you're carrying a cute new look.

###  the makeover color schemes, by the name shown in the menu. each palette cycles over an item's colors.

- **21** LustWish (blue)
- **22** Pink and Black

### Activate

- **30** Which look are we going for?
- **36** nothing takes the color!
- **37** You try really hard to make your stuff cuter, but none of it, like, wants to change color. Rude.
- **41** [stylist] gives [stylist.p_their()] things a quick makeover.
- **42** So much cuter!
- **42** Perfect. You're, like, a genius at this.
- **42** Ooh, it's totally you now.

## bimbo_overrides.dm

### Ui static data

- **28** You read the same line three times. Okay, finger on the page this time.
- **28** You recognize every single word. It's putting them together that's taking a minute.
- **28** You've been tracing the little loops in the signature. Back to the top.

## bimbo_attack.dm (dormant)

### Bimbo attack

- **29** Pink Attack
- **30** Oh no. Here it comes again...

### On apply

- **36** [owner] suddenly flushes bright pink.
- **38** Oh no. Not now. That tingle's back.
- **39** Your heartbeat goes thick and pink. Here it comes.
- **40** Uh oh. You know that feeling. Everybody act normal.

### On remove

- **49** It ebbs. You're still pink. You're always still pink.
- **50** The wave passes, leaving you giggly, flushed and a little dumber than before. Probably.

### Tick

- **63** [owner] stops short, flushed pink and breathing hard.
- **64** You have to stop and hold on to something while it rolls through you.
- **71** A hot flush rolls up from your belly and makes your knees wobble.
- **72** Your hips rock once, all by themselves.
- **73** Something between your legs feels warm. Your knees shudder.
- **74** Your lips throb, glossy and heavy.
- **75** Every thought you had goes fizzy and floats away.

## bimbo_pda_theme.dm

### Ui act

- **36** Like, why would you ever want it any other color?

## bimbo_outfits.dm

### **

- **15** bunrunner suit

## bimbonium.dm

### Bimbonium

- **14** Bimbonium
- **15** A glittering pink fluid from LustWish. It melts inhibitions, attention spans and dress codes.
- **17** bubblegum and bad decisions

### Overdose start

- **47** So much pink! Your thoughts melt into a warm, giggly haze!

## Other player-facing lines

- **human.dm 25** The unusually firm, symmetrical contours suggest cosmetic implants.
- **influences.dm 166** You can tell it's supposed to mean something. You don't get it.
- **bimbo.tsx** WARNING: early in the shift the change takes you, and you are permanently bimbofied at full intensity: reality overwrite, outfit, ID and all. Nothing on the station can undo it.

## Accent vocabulary

From bimbo_speech.dm. The left column is the input. A single expression is a possible opener, closer or protected word.

| Line | Words |
|---|---|
| | **bimbo negations** |
| 2 | not · no · never · don't · can't · won't · isn't · aren't · didn't · doesn't · wasn't · nothing · nobody |
| 8 | like, |
| 10 | Omg, |
| | **bimbo kept words** |
| 16 | help · security · medical · engineering · science · cargo · service · command |
| 17 | medbay · brig · bridge · captain · doctor · paramedic · officer · warden |
| 18 | emergency · evacuate · shuttle · maintenance · atmospherics · chemistry · virology |
| 19 | robotics · genetics · kitchen · botany · library · chapel · janitor · quartermaster |
| 20 | syndicate · changeling · traitor · cultist · fire · plasma · bleeding · breach |
| 21 | not · no · never · nothing · nobody · none |
| | **bimbo emergency words** |
| 26 | help · emergency · evacuate · fire · plasma · breach · bleeding · dying · dead · died |
| 27 | syndicate · syndie · nukie · nukies · changeling · ling · traitor · cult · cultist · heretic |
| 28 | bomb · explosion · murder · murderer · killed · killing · shot · stabbed · attack · attacking |
| 29 | singularity · singulo · tesla · supermatter · delam · delaminating · meteor · meteors |
| 30 | blob · xeno · xenos · spider · spiders · carp · hostage · arrest · medic · crit |
| | **bimbo accent** |
| 35 | yes → totally |
| 36 | yeah → totally |
| 37 | yep → uh-huh |
| 38 | nope → nuh-uh |
| 39 | very → super |
| 40 | really → literally |
| 41 | so → sooo |
| 42 | great → amazing |
| 43 | nice → cute |
| 44 | bad → icky |
| 45 | terrible → sooo gross |
| 46 | awful → gross |
| 47 | hello → hiii |
| 48 | hi → hiii |
| 49 | hey → heyyy |
| 50 | bye → byeee |
| 51 | goodbye → byeee |
| 52 | thanks → thank youuu |
| 53 | friend → bestie |
| 54 | friends → besties |
| 55 | buddy → bestie |
| 56 | dude → babe |
| 57 | okay → kay |
| 58 | ok → kay |
| 59 | sure → for sure |
| 60 | beautiful → gorgeous |
| 61 | strange → weird |
| 62 | suspicious → sketchy |
| 63 | interesting → cool |
| 64 | excellent → amazing |
| 65 | important → super important |
| 66 | wow → omg |
| 67 | absolutely → totes |
| 68 | approximately → about |
| 69 | complicated → super confusing |
| 70 | extremely → super |
| 71 | immediately → right now |
| 72 | irritating → so annoying |
| 73 | presumably → I guess |
| 74 | ridiculous → literally insane |
| 75 | adorable → sooo cute |
| 76 | malfunctioning → acting all weird |
| 77 | definitely → totally |
| 78 | perfect → literally perfect |
| | **bimbo contractions** |
| 83 | I am → I'm |
| 84 | I will → I'll |
| 85 | I would → I'd |
| 86 | I have → I've |
| 87 | you are → you're |
| 88 | You are → You're |
| 89 | you will → you'll |
| 90 | You will → You'll |
| 91 | we are → we're |
| 92 | We are → We're |
| 93 | they are → they're |
| 94 | They are → They're |
| 95 | it is → it's |
| 96 | It is → It's |
| 97 | that is → that's |
| 98 | That is → That's |
| 99 | what is → what's |
| 100 | What is → What's |
| 101 | there is → there's |
| 102 | There is → There's |
| 103 | do not → don't |
| 104 | Do not → Don't |
| 105 | does not → doesn't |
| 106 | Does not → Doesn't |
| 107 | did not → didn't |
| 108 | Did not → Didn't |
| 109 | is not → isn't |
| 110 | are not → aren't |
| 111 | was not → wasn't |
| 112 | were not → weren't |
| 113 | cannot → can't |
| 114 | can not → can't |
| 115 | will not → won't |
| 116 | would not → wouldn't |
| 117 | should not → shouldn't |
| 118 | could not → couldn't |
| 119 | have not → haven't |
| 120 | has not → hasn't |
| | **bimbo casual contractions** |
| 125 | want to → wanna |
| 126 | Want to → Wanna |
| 127 | kind of → kinda |
| 128 | sort of → sorta |
| | **bimbo openers** |
| 134 | um · uh · so · sooo · okay · ok · kay · like · hey · heyyy · oh · omg · well · hmm · wait · hi · hiii · hello |
| 135 | god · gosh · omfg · wow · ugh · ew · eww · aw · aww · ah · yay · yes · yeah · yep · yup · no · nope |
| 136 | oops · jeez · geez · damn · fuck · shit · holy · dude · girl · lol · babe · hun · bestie · ooh · totally |
| | **bimbo happy words** |
| 141 | love · cute · yay · amazing · awesome · hot · pretty · gorgeous · fun · nice · great · happy · thanks · thank · kiss · sexy |
| | **bimbo sad words** |
| 146 | sad · sorry · scared · afraid · hurt · hurts · ow · ouch · bad · broken · lost · lonely · tired · confused · worried · miss |
| | **bimbo mannerisms** |
| 152 | openers · Um, · Like, · Okay so, · Sooo, · Okay, like, |
| 153 | closers · , you know? · , right? · , like, totally · hehe · ? · , or whatever |
| 156 | openers · Omg, · Oh my god, · Yay, · Ooh, · Eee, |
| 157 | closers · !! · hehe · ~ · , like, sooo much · ! |
| 160 | openers · Um, · Aw, · Ugh, · Like, |
| 161 | closers · ... · , like, seriously · , kinda · ... |
| 164 | openers · Wait, · Um, so · Okay but · Like, · Hold on, |
| 165 | closers |
| 168 | openers · Omg, · Oh my god, · Omg omg, |
| 169 | closers |
| | **bimbo drawn out** |
| 175 | please → pleeease |
| 176 | so → sooo |
| 177 | cute → cuuute |
| 178 | love → loooove |
| 179 | omg → omggg |
| 180 | totally → tooootally |
| 181 | hi → hiii |
| 182 | yes → yesss |
| 183 | wait → waaait |
| 184 | hot → sooo hot |
| 185 | pretty → sooo pretty |
| 268 | my outfit → my whole look |
| 269 | my lipstick → my fave lipstick |
| 270 | my high heels → my killer heels |
| 271 | my figure → my pornbody |
| 272 | my breast implants → my pumpjugs |
| 273 | my breasts → my milkers |
| 274 | my butt → my clapcakes |
| 275 | my makeup → my glam |
| 276 | my reflection → my best angle |
