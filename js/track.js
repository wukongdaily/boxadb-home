/* 盒子助手宣传页事件埋点 —— 只依赖 Clarity 的 window.clarity 桩函数。
   Clarity 被拦截或未加载时静默降级，不影响链接跳转与任何页面功能。 */
(function () {
  "use strict";

  function send(name) {
    try {
      if (typeof window.clarity === "function") window.clarity("event", name);
    } catch (e) {
      /* 埋点失败绝不能影响用户操作 */
    }
  }

  function bind() {
    var nodes = document.querySelectorAll("[data-track]");
    for (var i = 0; i < nodes.length; i++) {
      (function (el) {
        el.addEventListener("click", function () {
          send(el.getAttribute("data-track"));
        }, { passive: true });
      })(nodes[i]);
    }
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", bind);
  } else {
    bind();
  }
})();
