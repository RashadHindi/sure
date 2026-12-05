import { Controller } from "@hotwired/stimulus";
import * as d3 from "d3";

// Daily net zakatable wealth against that day's nisab, with markers where the
// zakat year (hawl) restarted and where zakat became due, and the running
// hawl shaded. Data shape comes from ZakatHelper#zakat_chart_payload.
export default class extends Controller {
  static values = { data: Object };

  connect() {
    this._draw = this._draw.bind(this);
    if (typeof ResizeObserver !== "undefined") {
      this._observer = new ResizeObserver(this._draw);
      this._observer.observe(this.element);
    } else {
      this._draw();
    }
    this._themeObserver = new MutationObserver(this._draw);
    this._themeObserver.observe(document.documentElement, {
      attributes: true,
      attributeFilter: ["data-theme"],
    });
    // Saving a change redirects back here as a Turbo morph refresh, which
    // keeps this controller but replaces the drawn SVG with the server's
    // empty container, without a resize to trigger a redraw.
    document.addEventListener("turbo:morph", this._draw);
  }

  dataValueChanged() {
    if (this._draw) this._draw();
  }

  disconnect() {
    this._observer?.disconnect();
    this._themeObserver?.disconnect();
    document.removeEventListener("turbo:morph", this._draw);
  }

  _draw() {
    const root = this.element;
    root.innerHTML = "";
    const data = this.dataValue || {};
    const series = (data.series || []).map((d) => ({
      date: new Date(`${d.date}T00:00:00`),
      wealth: d.wealth,
      nisab: d.nisab,
    }));
    const width = root.clientWidth;
    const height = root.clientHeight || 256;
    if (!series.length || width <= 0) return;

    const isDark =
      document.documentElement.getAttribute("data-theme") === "dark";
    const textPrimary = isDark ? "#ffffff" : "#171717";
    const textSecondary = isDark ? "#cfcfcf" : "#737373";
    const grid = isDark ? "rgba(255,255,255,0.10)" : "rgba(0,0,0,0.08)";
    const warning = "var(--color-yellow-600)";
    const success = "var(--color-green-600)";
    const destructive = "var(--color-red-600)";

    const margin = {
      top: 12,
      right: 12,
      bottom: 24,
      left: width < 400 ? 8 : 64,
    };
    const innerW = width - margin.left - margin.right;
    const innerH = height - margin.top - margin.bottom;

    const x = d3
      .scaleTime()
      .domain(d3.extent(series, (d) => d.date))
      .range([0, innerW]);
    const yMax = d3.max(series, (d) => Math.max(d.wealth, d.nisab || 0)) || 1;
    const yMin = Math.min(
      0,
      d3.min(series, (d) => d.wealth),
    );
    const y = d3
      .scaleLinear()
      .domain([yMin, yMax * 1.08])
      .nice()
      .range([innerH, 0]);

    const svg = d3
      .select(root)
      .append("svg")
      .attr("width", width)
      .attr("height", height)
      .attr("aria-hidden", "true");
    const g = svg
      .append("g")
      .attr("transform", `translate(${margin.left},${margin.top})`);

    const byDate = new Map(series.map((d) => [d.date.getTime(), d]));
    const parse = (s) => new Date(`${s}T00:00:00`);

    if (data.hawlStart) {
      const start = Math.max(0, x(parse(data.hawlStart)));
      const end = Math.min(innerW, x(parse(data.hawlDue)));
      g.append("rect")
        .attr("x", start)
        .attr("y", 0)
        .attr("width", Math.max(0, end - start))
        .attr("height", innerH)
        .attr("fill", success)
        .attr("opacity", 0.07);
    }

    g.append("g")
      .call(
        d3
          .axisLeft(y)
          .ticks(4)
          .tickSize(-innerW)
          .tickFormat(width < 400 ? "" : (v) => this._fmt(v, data.currency)),
      )
      .call((sel) => sel.select(".domain").remove())
      .call((sel) => sel.selectAll("line").attr("stroke", grid))
      .call((sel) =>
        sel.selectAll("text").attr("fill", textSecondary).attr("font-size", 11),
      );

    g.append("g")
      .attr("transform", `translate(0,${innerH})`)
      .call(
        d3
          .axisBottom(x)
          .ticks(Math.max(2, Math.floor(innerW / 110)))
          .tickSizeOuter(0),
      )
      .call((sel) => sel.select(".domain").attr("stroke", grid))
      .call((sel) => sel.selectAll("line").remove())
      .call((sel) =>
        sel.selectAll("text").attr("fill", textSecondary).attr("font-size", 11),
      );

    g.append("path")
      .datum(series.filter((d) => d.nisab != null))
      .attr("fill", "none")
      .attr("stroke", warning)
      .attr("stroke-width", 1.5)
      .attr("stroke-dasharray", "5 4")
      .attr(
        "d",
        d3
          .line()
          .x((d) => x(d.date))
          .y((d) => y(d.nisab)),
      );

    g.append("path")
      .datum(series)
      .attr("fill", "none")
      .attr("stroke", textPrimary)
      .attr("stroke-width", 1.75)
      .attr(
        "d",
        d3
          .line()
          .x((d) => x(d.date))
          .y((d) => y(d.wealth)),
      );

    const marker = (dateStr, color) => {
      const date = parse(dateStr);
      const point = byDate.get(date.getTime());
      if (!point) return;
      g.append("circle")
        .attr("cx", x(date))
        .attr("cy", y(point.wealth))
        .attr("r", 4.5)
        .attr("fill", color)
        .attr("stroke", "var(--color-container)")
        .attr("stroke-width", 2);
    };
    (data.resets || []).forEach((r) => marker(r.date, destructive));
    (data.dues || []).forEach((d) => marker(d.date, success));
  }

  _fmt(amount, currency) {
    try {
      return new Intl.NumberFormat(undefined, {
        style: "currency",
        currency: currency || "USD",
        notation: "compact",
        maximumFractionDigits: 1,
      }).format(amount);
    } catch {
      return Math.round(amount).toLocaleString();
    }
  }
}
