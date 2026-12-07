// Plays each clip only while it is on screen. A clip is a <video> with its controls showing,
// so with no script, or for a reader who asked for less motion, it waits to be played by hand.
(function () {
  "use strict";
  var clips = document.querySelectorAll("figure.clip video");
  var still = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  if (!clips.length || still || !("IntersectionObserver" in window)) {
    return;
  }
  var watch = new IntersectionObserver(function (entries) {
    entries.forEach(function (entry) {
      var clip = entry.target;
      if (!entry.isIntersecting) {
        clip.pause();
        return;
      }
      var started = clip.play();
      if (started && started.catch) {
        // A browser that will not start it gives the reader the controls back.
        started.catch(function () { clip.controls = true; });
      }
    });
  }, { threshold: 0.25 });
  Array.prototype.forEach.call(clips, function (clip) {
    clip.controls = false;
    watch.observe(clip);
  });
})();
