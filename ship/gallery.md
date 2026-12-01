---
title: Gallery
description: Demos that draw with BPL in your browser.
toc: false
---

Choose a demo to run it. The **Code** tab shows the demo's BPL, which you can edit and run again with **▶ Run**, or Ctrl-Enter (Cmd-Enter on a Mac). **Reset** restores the demo's original code and runs it. Each run starts a new session. The interpreter runs in your browser, as in the [playground](playground.md).

::: {.column-screen-inset-right}
```{=html}
<div id="bpl-toolbar"></div>
<div id="gallery">
<nav id="demos">
<a href="#attractor"></a>
<a href="#dragon"></a>
<a href="#flow"></a>
<a href="#boids"></a>
<a href="#reaction"></a>
<a href="#phyllotaxis"></a>
<a href="#mandelbrot"></a>
<a href="#mandelbrot32"></a>
<a href="#orbits"></a>
</nav>
<div class="gallery-main">
<div class="gallery-bar">
<div class="gallery-tabs" role="tablist">
<button type="button" role="tab" data-tab="gallery-output" aria-selected="true">Output</button>
<button type="button" role="tab" data-tab="gallery-code" aria-selected="false">Code</button>
</div>
<div class="bpl-buttons">
<button id="run" class="bpl-btn bpl-btn-primary" type="button" title="Run" aria-label="Run">▶</button>
<button id="reset" class="bpl-btn" type="button">Reset</button>
</div>
</div>
<div id="gallery-output" role="tabpanel"><div id="output" class="output"></div><p id="about"></p></div>
<div id="gallery-code" role="tabpanel" hidden><div id="code" class="bpl-editor" data-bpl></div></div>
</div>
</div>
<script type="module" src="playground/gallery.js"></script>
```
:::
