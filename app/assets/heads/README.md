# Head drawings (layer 1: head base)

Put your own head drawings here. Until a file exists, the app draws a simple
placeholder head instead, so you can add them one by one.

| File name        | Head style in the app |
|------------------|-----------------------|
| `classic.png`    | Classic (two buns)    |
| `cat_ears.png`   | Cat ears              |
| `frog_hat.png`   | Frog hat              |
| `sleepy.png`     | Sleepy (night cap)    |
| `dramatic.png`   | Dramatic (big bow)    |

## Drawing rules (so every piece fits)

- **512 × 512 px**, transparent background (PNG)
- Face circle centred, about **72%** of the canvas wide, centre at **56%** from the top
- **No eyes or mouth** here: those are separate layers in `assets/faces/`
- Outline colour **#2B2220** (Ink), flat colours + max 1 shadow tone, no soft brushes
- Brush size: about **12 px** on this 512 px canvas (matches the 6 px lines on the body)

To add a new head style, also add its name to `headStyles` in
`lib/widgets/head_painters.dart` and to `HEAD_STYLES` in
`backend/app/routers/fighters.py`.
