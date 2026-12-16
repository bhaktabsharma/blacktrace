const stage = document.querySelector(".game-stage");
const frame = stage?.querySelector("iframe");
const launch = document.querySelector(".load-game");
const fullscreen = document.querySelector(".fullscreen-button");

launch?.addEventListener("click", (event) => {
  event.preventDefault();
  if (frame && !frame.hasAttribute("src")) frame.src = frame.dataset.src;
  stage?.classList.add("is-loaded");
  stage?.scrollIntoView({ behavior: "smooth", block: "center" });
});

fullscreen?.addEventListener("click", () => {
  if (frame?.requestFullscreen) frame.requestFullscreen();
});
