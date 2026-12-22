/* UI-only enhancements: never change image coordinates or measurement state. */
(function () {
  "use strict";
  function resizePlot() {
    window.dispatchEvent(new Event("resize"));
  }
  function expandPlot(expanded) {
    var viewer = document.getElementById("plot_viewer");
    var button = document.getElementById("plot_fullscreen");
    if (!viewer || !button) return;
    viewer.classList.toggle("is-expanded", expanded);
    button.setAttribute("aria-pressed", String(expanded));
    button.textContent = expanded ? "Exit expanded view (Esc)" : "Expand plot";
    document.body.classList.toggle("plot-is-expanded", expanded);
    resizePlot();
    button.focus();
  }
  $(document).on("click", "#plot_fullscreen", function () {
    expandPlot(this.getAttribute("aria-pressed") !== "true");
  });
  $(document).on("keydown", function (event) {
    if (event.key === "Escape" &&
        document.querySelector(".plot-viewer.is-expanded")) {
      expandPlot(false);
    }
  });
  $(document).on("shown.bs.tab", function () {
    expandPlot(false);
  });
  function enhanceDirectoryChooser() {
    var modal = $("#frames_dir_btn-modal");
    var choice = modal.find(".sF-textChoice");
    if (!choice.length || modal.find(".frames-path-entry").length) return;
    // Reuse shinyFiles' existing input and navigation handlers.
    var entry = $("<div>", { "class": "frames-path-entry" });
    $("<label>", { "for": "frames_path_entry",
      text: "Paste or type a directory path" }).appendTo(entry);
    choice.appendTo(entry);
    entry.insertBefore(modal.find(".sF-dirWindow"));
    // The original dropdown toggle would overwrite pasted text on focus.
    choice.off("click");
    choice.find("> button").hide();
    choice.find("input").attr({
      id: "frames_path_entry",
      placeholder: "Paste the full directory path, then click Go to path",
      "aria-label": "Directory path"
    }).on("input", function () {
      // Pasting with the mouse must enable shinyFiles' path navigation button.
      $(this).trigger("keyup");
    });
    choice.find("ul button").text("Go to path")
      .attr({ title: "Open this directory; then click Select",
              "aria-label": "Go to path" });
    $("<p>", { "class": "help-block",
      text: "Click Go to path to navigate, then Select to load the frames."
    }).appendTo(entry);
  }
  // shinyFiles creates its own modal without Bootstrap's shown.bs.modal event.
  $(function () {
    enhanceDirectoryChooser();
    new MutationObserver(enhanceDirectoryChooser).observe(document.body, {
      childList: true, subtree: true
    });
  });
})();
