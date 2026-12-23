Make one celebration animation for my iPhone app Mei, as a video, a beat by beat spec and separate transparent pictures, so I can rebuild it in code. It has to be as rich and polished as First-tick.mp4 (in quality-bar/). Watch that video first: the depth, the weight, the light, the way one thing turns into the next, and Mei's acting. Match that level with a completely new story.

THE APP
Mei is a calm app for people with ADHD. Mei is a white cat who holds round black sunglasses. On the Good things screen the person writes one good thing about today, for example "The sun came out", and taps "Keep it". This animation plays right after that tap, once a day.

THE IDEA
Your good thing becomes a light. The card with your own words turns into a paper lantern with cat ears. Mei reads it, you light it together, it floats up, and it joins all the good things you kept before. The feeling: someone listened, and this small thing is worth keeping.

ATTACHED
- Screen-start.png: the exact first frame. Screen-end.png: the screen as it looks today after keeping a good thing.
- Lantern-in-the-app.png: the small cat lantern that hangs in Mei's room. Yours is the same lantern, drawn big, without the star and with a periwinkle cap instead of the gold one.
- mei-parts/: Mei in 31 parts, each 510 x 540, all on the same canvas. Stacked, they make Mei. Move, turn, scale and swap them. Never redraw Mei and never add a body part. The arm on the right side of the picture always holds the sunglasses, so use the arm on the left side for the boop and the string.
- quality-bar/First-tick.mp4: the level to reach. quality-bar/Example-spec.md: the way I need the spec written.
- fonts/: Caveat Bold for the person's words and the last line, Nunito for everything else.

CANVAS
A 402 x 874 pt stage. Video 1206 x 2622, 60 fps, silent, H.264. White Mei, no clothes.

PART 1: FROM CARD TO LANTERN (about 2.6 s, starts at the tap)
1. 0.0 to 0.5: the button squashes under the finger. The X, the title, the label, the button and the small Mei slip away softly. The white card stays, lifts toward us and leans in 3D with a soft shadow. The words never leave the card. The page deepens from day blue to a clear evening blue.
2. 0.5 to 1.2: the card breathes in, then its left and right edges curl back and close into a round paper lantern. It swells once like a balloon filling with air, paper ribs appear, and two cat ears pop up, one and then the other. A little periwinkle cap and string drop in under it and swing. The words are now curved around its front. This is the magic trick of the piece: one continuous change, no cut, no flash, no cloud of smoke to hide it.
3. 1.2 to 2.0: Mei hops in from the right with real weight, lands beside the lantern, leans in and reads it. The eyes travel along the words. Then the face goes soft: a small smile, pink cheeks.
4. 2.0 to 2.6: Mei looks at you and lifts a paw next to the lantern, asking. A white pill appears under it: "Tap to light it".

PART 2: WAITING FOR THE TAP (one 6 s loop that repeats without a visible seam)
Mei is never still: a look at the lantern, a look at you, a shy sway, one tiny pat that makes the lantern swing, a blink, an ear flick. The lantern hangs in the air and turns a little.

PART 3: THE LIGHT (about 5.6 s, starts at the second tap; call that moment L)
1. L+0.0 to 0.5: Mei winds up and boops the lantern. A small heart of light jumps from the paw into it. The light fills the paper from the bottom to the top, and the words glow and stay easy to read. Warm light falls on Mei's face, belly and paws, and a soft pool of it lies on the floor.
2. L+0.5 to 1.6: the lantern wants to go up. Mei holds the string. It pulls once, then again, and Mei stretches tall. Then both feet leave the ground: wide eyes, little kicks, a slow swing from side to side. Mei lets go, drops, lands with a deep squash, shakes it off and looks up, delighted. This is the funny beat. Give it time to be read.
3. L+1.6 to 3.2: the camera rises with the lantern, slowly at first. Out of the evening come the lanterns from before, near and far, at different sizes, drifting at different speeds. The far ones are smaller, softer and out of focus. Each one is a good thing this person kept.
4. L+3.2 to 3.9: the new lantern finds its own free place. The others greet it: a gentle wave of light runs outward from it, lantern by lantern. Hold here for a breath. This is the picture people should remember.
5. L+3.9 to 5.6: the camera comes back down to Mei, warm light on the fur, happy eyes, one slow wink. "That's a good one." writes itself on above Mei in Caveat. A few lanterns stay high in the picture. Then everything settles into the finished Good things screen: the white card with today's words rises from below. Design that last frame so the lanterns stay at the top of the screen, behind the title and Mei. Keep the text and the buttons of Screen-end.png.

LOOK
- Colours: periwinkle #6C8CF5 and #86A2F8, evening blue #4F66D8, button blue #4F6FE8, deep blue words #2C3D88, white, and the lantern's own cream #FFF6E4. The lit paper may warm to #FFE9C9. Pink only for the heart and the cheeks. No yellow, no gold, no orange, no purple and no black sky.
- Flat, clean shapes with one soft shade. The lantern has a thin dark outline like Mei's. Soft shadows, real depth, some blur for things that are far away.
- No confetti, no turning rays, no rings, no flash, no fireworks, no coins or stars. The light is the celebration.
- No jars, envelopes, mailboxes, balloons or hearts raining down. Other moments in my app use those.
- An original story and design, with nothing taken from another app, film or game.

MOTION
- Every move has a wind-up, a follow-through and weight. Ears and tail follow the body late. Landings squash and settle.
- Things overlap: the next beat starts before the last one ends. Nothing pops in from nowhere and nothing jumps.
- Everything must be a pure function of time, made only of pictures and simple shapes that move, turn, scale, bend, fade or blur, so it can run live on an iPhone at 60 fps. No simulated physics, and no particles that depend on the frame before.

IT MUST ALSO WORK WHEN
- The words are short ("Tea") or 80 letters long on three lines. Say how the text size changes.
- It is the person's very first good thing, so there are no lanterns from before. The new one is then alone in a wide quiet sky, and that must look beautiful too, not empty.
- There are 1 to 12 lanterns from before. More than 12 still shows 12. Give the position, size, depth and drift of all 12 places, plus the place for the new one.
- Mei is black, orange, grey or pink. Only the parts change, so the light on Mei must work on dark fur.
- The day was hard. Keep it warm and gentle, never loud.
- The person taps to skip. Say what they see and how it ends in 0.3 s.

DELIVER
1. Mei-good-thing.mp4: part 1, the waiting loop once, then part 3, in one take.
2. Mei-good-thing-spec.md: written like Example-spec.md. For every beat: the time, what moves, from where to where in points, scale, turn, opacity and easing. Also the layers from back to front, the camera's path, which Mei parts are used when, and how the card bends into the lantern, step by step. Add a list of vibration taps with their times, at most ten.
3. parts/: every new picture as its own transparent PNG at 3x: the lantern unlit, the lantern lit, its ears, its cap and string, the light on Mei, the light on the floor, the soft glow, a far lantern, and the evening sky without transparency. Draw no words on them, because the app writes those.
4. stills/: six frames: the card half turned into a lantern, Mei reading, Mei lifted off the floor, the sky with 12 lanterns, the sky for a very first good thing, and an 80 letter good thing.

BEFORE YOU SEND IT
Look at the video frame by frame and fix anything that jumps, slides on the floor, crosses Mei's face, or makes the words hard to read. Then ask yourself if it is as good as First-tick.mp4. If it is not, make it better first.
