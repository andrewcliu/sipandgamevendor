import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["image", "pins", "list", "labelInput", "orientationInput", "priceInput"]
  static values = {
    createUrl: String,
    baseUrl: String
  }

  placeTable(event) {
    if (event.target !== this.imageTarget) return

    const rect = this.imageTarget.getBoundingClientRect()
    if (!rect.width || !rect.height) return

    const xPct = Number((((event.clientX - rect.left) / rect.width) * 100).toFixed(3))
    const yPct = Number((((event.clientY - rect.top) / rect.height) * 100).toFixed(3))

    const labelInput = this.hasLabelInputTarget
      ? this.labelInputTarget
      : this.element.querySelector("[data-floor-map-editor-label-input]")
    const orientationInput = this.hasOrientationInputTarget
      ? this.orientationInputTarget
      : this.element.querySelector("[data-floor-map-editor-orientation-input]")
    const priceInput = this.hasPriceInputTarget
      ? this.priceInputTarget
      : this.element.querySelector("[data-floor-map-editor-price-input]")

    const label = labelInput?.value?.trim() || `T-${Date.now().toString().slice(-3)}`
    const orientation = orientationInput?.value === "horizontal" ? "horizontal" : "vertical"
    const priceOverride = priceInput?.value?.trim()

    const payload = {
      floor_table: {
        label,
        x_pct: xPct,
        y_pct: yPct,
        orientation,
        active: true
      }
    }

    if (priceOverride !== "") {
      payload.floor_table.price_override = priceOverride
    }

    fetch(this.createUrlValue, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json",
        "X-CSRF-Token": this.csrfToken()
      },
      body: JSON.stringify(payload)
    })
      .then(async (response) => {
        const data = await response.json().catch(() => ({}))
        if (!response.ok) {
          throw new Error((data.errors || ["Could not place table"]).join(", "))
        }
        return data
      })
      .then((table) => {
        const normalized = { ...table, orientation: table.orientation || orientation }
        this.appendPin(normalized)
        this.appendRow(normalized)
        if (labelInput) labelInput.value = ""
      })
      .catch((error) => {
        alert(error.message)
      })
  }

  selectPin(event) {
    event.stopPropagation()
    const id = event.currentTarget.dataset.tableId
    this.element.querySelectorAll("[data-table-id]").forEach((el) => {
      el.classList.remove("btn-info", "border", "border-light")
      el.classList.add("btn-warning", "text-dark")
    })
    event.currentTarget.classList.remove("btn-warning", "text-dark")
    event.currentTarget.classList.add("btn-info", "border", "border-light")

    const row = this.listTarget?.querySelector(`[data-table-row="${id}"]`)
    row?.scrollIntoView({ behavior: "smooth", block: "nearest" })
  }

  appendPin(table) {
    if (!this.hasPinsTarget) return

    const orientation = table.orientation === "horizontal" ? "horizontal" : "vertical"
    const dims = this.orientationDims(orientation)

    const btn = document.createElement("button")
    btn.type = "button"
    btn.className = "btn btn-sm btn-warning text-dark rounded-1 position-absolute shadow"
    btn.style.left = `${table.x_pct}%`
    btn.style.top = `${table.y_pct}%`
    btn.style.width = dims.width
    btn.style.height = dims.height
    btn.style.padding = "0"
    btn.style.transform = "translate(-50%, -50%)"
    btn.style.pointerEvents = "auto"
    btn.dataset.tableId = table.id
    btn.dataset.orientation = orientation
    btn.dataset.action = "click->floor-map-editor#selectPin"
    btn.title = `Table ${table.label} (${orientation})`
    btn.setAttribute("aria-label", `Table ${table.label}`)

    const sr = document.createElement("span")
    sr.className = "visually-hidden"
    sr.textContent = `Table ${table.label}`
    btn.appendChild(sr)

    this.pinsTarget.appendChild(btn)
  }

  appendRow(table) {
    if (!this.hasListTarget) return

    const orientation = table.orientation === "horizontal" ? "horizontal" : "vertical"
    const orientBadge = orientation === "horizontal" ? "H" : "V"

    const row = document.createElement("div")
    row.className = "list-group-item bg-transparent text-light border-secondary border-opacity-25 d-flex justify-content-between align-items-center gap-2"
    row.dataset.tableRow = table.id

    const priceHtml = table.price_override != null
      ? `<span class="text-info ms-1">$${Number(table.price_override).toFixed(2)}</span>`
      : ""

    const deleteUrl = `${this.baseUrlValue}/${table.id}`

    row.innerHTML = `
      <div class="small">
        <span class="text-warning">${this.escapeHtml(table.label)}</span>
        <span class="text-white-50 ms-1">(${table.x_pct}%, ${table.y_pct}%)</span>
        <span class="text-white-50 ms-1">${orientBadge}</span>
        ${priceHtml}
      </div>
      <form class="button_to" method="post" action="${deleteUrl}" data-turbo-confirm="Remove table ${this.escapeHtml(table.label)}?">
        <input type="hidden" name="_method" value="delete">
        <input type="hidden" name="authenticity_token" value="${this.escapeHtml(this.csrfToken())}">
        <button class="btn btn-sm btn-outline-danger rounded-pill py-0 px-2" type="submit">Delete</button>
      </form>
    `

    this.listTarget.appendChild(row)
  }

  orientationDims(orientation) {
    return orientation === "horizontal"
      ? { width: "34px", height: "20px" }
      : { width: "20px", height: "34px" }
  }

  csrfToken() {
    return document.querySelector('meta[name="csrf-token"]')?.content || ""
  }

  escapeHtml(value) {
    return String(value)
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;")
  }
}