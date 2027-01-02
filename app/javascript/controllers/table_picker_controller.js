import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["pin", "inputs", "count"]
  static values = { max: Number }

  connect() {
    this.syncState()
  }

  toggle(event) {
    const button = event.currentTarget
    if (button.disabled || button.dataset.permanentlyDisabled === "true") {
      event.preventDefault()
      event.stopImmediatePropagation()
      return
    }

    const tableId = String(button.dataset.tableId)
    const existingInput = this.inputsTarget.querySelector(`input[data-table-id="${tableId}"]`)

    if (existingInput) {
      existingInput.remove()
      button.classList.remove("btn-success")
      button.classList.add("btn-warning", "text-dark")
    } else {
      const max = this.effectiveMax()
      const currentIds = this.selectedIds()

      if (max !== null && currentIds.length >= max) {
        event.preventDefault()
        event.stopImmediatePropagation()
        this.syncState()
        return
      }

      const input = document.createElement("input")
      input.type = "hidden"
      input.name = "floor_table_ids[]"
      input.value = tableId
      input.dataset.tableId = tableId
      this.inputsTarget.appendChild(input)

      button.classList.remove("btn-warning", "text-dark")
      button.classList.add("btn-success")
    }

    this.syncState()
  }

  selectedIds() {
    return Array.from(this.inputsTarget.querySelectorAll('input[name="floor_table_ids[]"]'))
      .map((el) => String(el.value))
  }

  effectiveMax() {
    const attr = this.element.getAttribute("data-table-picker-max-value")
    const cleaned = attr ? String(attr).replace(/^["']+|["']+$/g, "").trim() : ""
    const raw = cleaned !== "" ? Number(cleaned) : this.maxValue
    return Number.isFinite(raw) && raw > 0 ? raw : null
  }
  
  syncState() {
    const selected = new Set(this.selectedIds())
    const max = this.effectiveMax()
    const atLimit = max !== null && selected.size >= max

    if (this.hasCountTarget) {
      this.countTarget.textContent = selected.size
    }

    this.pinTargets.forEach((pin) => {
      const permanent = pin.dataset.permanentlyDisabled === "true"
      if (permanent) {
        pin.disabled = true
        return
      }

      const isSelected = selected.has(String(pin.dataset.tableId))
      const shouldLock = atLimit && !isSelected

      pin.disabled = shouldLock
      pin.setAttribute("aria-disabled", shouldLock ? "true" : "false")
      pin.style.pointerEvents = shouldLock ? "none" : ""
      pin.classList.toggle("opacity-50", shouldLock)
    })
  }
}