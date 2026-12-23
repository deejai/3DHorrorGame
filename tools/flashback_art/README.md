# Flashback pictures

Makes the flashback stills with the same six faces in every picture, in the painted sepia look of
`Images/placeholder/dad_listening_to_voicemail.png`. Everything runs on one desktop graphics card
(tested on an 8 GB RX 580), for free.

## The steps

1. **Cast.** One plain, passport-style portrait per character, in `cast/`. These are the masters:
   use them as the reference every time and don't replace them once pictures exist. Richard and
   Maddy were made from the two original paintings. Nobody here is a real person; keep it that way.
2. **Room.** An empty room as a realistic photo (`jobs/plates.json`). An old wireframe or a sketch
   works as the reference for the layout.
3. **People, one per step** (`jobs/scenes.json`). The first reference is the picture so far, the second
   is one portrait. Look at each result before going on; a mistake carries into every later step.
4. **Paint.** `sepia.py` turns the finished photo into the painting, with the exact tones of the
   office picture.

```
cd some/work/folder            # with the portraits and the empty rooms in it
python3 make.py scenes.json c1            # about 3 minutes a picture
python3 sepia.py c3.png c3_painted.png    # needs opencv and numpy
blender -b --factory-startup -P stage.py -- stage_example.json
```

## What we learned

- Ask for a photo and paint it afterwards. Asking the model for a painting gives a cartoon.
- Say how many people there are: "There are exactly two people in the picture". Without it,
  Richard got two wives.
- Name the traits that must show (freckles, glasses, hair), then say what must not change.
- `stage.py` puts posed mannequins into the room picture. It's the best way to fix where someone
  stands and how large they are, such as a small figure in a doorway. It doesn't hold poses where
  people touch; describe those in words instead.
- A new person can change somebody already in the picture: the police officer became a second Maddy.
  After every step, `faces.py` checks that everyone else is still themselves. If not, `merge.py` cuts out
  only the new person and puts them into the last good picture.
- People added to a night scene come out lit like a studio photo. `moonlight.py` darkens them; do it
  before adding the next person. `glow_eyes.py` makes everyone's eyes glow in a painted picture.
- `cutout.py` cuts a full-body figure out of its plain background and paints it, for the flat figures of
  Christina and Madeline that stand in the house.
  Run `tools/prop_builders/figure_edges.py` on the result: it adds the clear border `Placeholder.make_cutout()` counts on.
- `polaroid.py` makes the photos the player finds in the house from the unpainted pictures.
- Two references at most, at 1024x576, with `--max-vram 4.3`. Three references, or two at 1280x720
  without the limit, fill an 8 GB card.

## What you need

- stable-diffusion.cpp, Vulkan build: https://github.com/leejet/stable-diffusion.cpp/releases (MIT)
- `flux-2-klein-4b-Q4_0.gguf`, `Qwen3-4B-Q4_K_M.gguf` and `flux2-klein-vae.safetensors` (all Apache-2.0)
- Point `SD_DIR` and `FLUX_DIR` at the folders they are in.

Steam asks you to declare AI-made art that ships in the game.
