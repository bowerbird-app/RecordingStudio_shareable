import { Controller } from "@hotwired/stimulus"

// Device share, lazy-sheet loading, JPEG preview states, and focus restore.
export default class extends Controller {
  static targets = ["native", "preview", "previewImage", "previewStatus", "previewRetry"]
  static values = { url: String, title: String, text: String, imageUrl: String, filename: String }

  connect() {
    this.sheetRequest = 0
    this.opener = null
    this.prepareSheet = this.prepareSheet.bind(this)
    this.restoreFocus = this.restoreFocus.bind(this)
    this.guardStaleSheet = this.guardStaleSheet.bind(this)
    document.addEventListener("click", this.prepareSheet, true)
    document.addEventListener("turbo:before-frame-render", this.guardStaleSheet)
    this.bindModalClose()
    this.revealNativeShare()
    this.syncPreviewIfReady()
  }

  disconnect() {
    document.removeEventListener("click", this.prepareSheet, true)
    document.removeEventListener("turbo:before-frame-render", this.guardStaleSheet)
    this.unbindModalClose()
  }

  prepareSheet(event) {
    const trigger = event.target.closest("[data-shareable-sheet-url]")
    if (!trigger) return

    const url = trigger.getAttribute("data-shareable-sheet-url")
    const modalId = trigger.getAttribute("data-modal-id")
    const modal = modalId ? document.getElementById(modalId) : null
    if (!url || !modal) return

    this.opener = trigger
    this.sheetRequest += 1
    modal.dataset.shareableSheetRequest = String(this.sheetRequest)
    modal.dataset.shareableSheetUrl = url
    modal.setAttribute("data-flat-pack--navigable-src-value", url)
    const frame = modal.querySelector("turbo-frame")
    if (!frame) return

    frame.dataset.shareableSheetRequest = String(this.sheetRequest)
    frame.removeAttribute("complete")
    frame.setAttribute("src", url)
  }

  guardStaleSheet(event) {
    const frame = event.target
    if (!(frame instanceof HTMLElement) || !frame.dataset.shareableSheetRequest) return

    const modal = frame.closest("[data-shareable-sheet-request]")
    if (!modal) return
    if (frame.dataset.shareableSheetRequest === modal.dataset.shareableSheetRequest) return

    event.preventDefault()
  }

  bindModalClose() {
    this.modalElement = this.element.id ? this.element : this.element.querySelector("[id]")
    if (!this.modalElement) this.modalElement = document.getElementById("shareable-sheet")
    this.modalElement?.addEventListener("close", this.restoreFocus)
    this.modalElement?.addEventListener("flat-pack--modal:close", this.restoreFocus)
  }

  unbindModalClose() {
    this.modalElement?.removeEventListener("close", this.restoreFocus)
    this.modalElement?.removeEventListener("flat-pack--modal:close", this.restoreFocus)
  }

  restoreFocus() {
    if (this.opener && typeof this.opener.focus === "function") this.opener.focus()
  }

  revealNativeShare() {
    if (typeof navigator.share !== "function" || !this.hasNativeTarget) return

    this.nativeTarget.hidden = false
    this.nativeTarget.classList.remove("hidden")
  }

  syncPreviewIfReady() {
    if (!this.hasPreviewImageTarget) return
    if (this.previewImageTarget.complete && this.previewImageTarget.naturalWidth > 0) {
      this.previewLoaded()
    }
  }

  previewLoaded() {
    if (this.hasPreviewStatusTarget) this.previewStatusTarget.hidden = true
    if (this.hasPreviewRetryTarget) this.previewRetryTarget.hidden = true
    if (this.hasPreviewImageTarget) this.previewImageTarget.hidden = false
  }

  previewFailed() {
    if (this.hasPreviewStatusTarget) {
      this.previewStatusTarget.hidden = false
      this.previewStatusTarget.textContent = "This image could not be loaded."
    }
    if (this.hasPreviewImageTarget) this.previewImageTarget.hidden = true
    if (this.hasPreviewRetryTarget) this.previewRetryTarget.hidden = false
  }

  retryPreview() {
    if (!this.hasPreviewImageTarget) return

    const image = this.previewImageTarget
    const source = image.getAttribute("src")
    if (this.hasPreviewStatusTarget) {
      this.previewStatusTarget.hidden = false
      this.previewStatusTarget.textContent = "Preparing image…"
    }
    if (this.hasPreviewRetryTarget) this.previewRetryTarget.hidden = true
    image.hidden = false
    image.removeAttribute("src")
    image.setAttribute("src", source)
  }

  async native(event) {
    event.preventDefault()
    if (typeof navigator.share !== "function") return

    try {
      const file = await this.shareFile()
      if (file && navigator.canShare && navigator.canShare({ files: [file] })) {
        await navigator.share({ files: [file], title: this.titleValue, text: this.textValue })
        return
      }

      await navigator.share({ title: this.titleValue, text: this.textValue, url: this.urlValue })
    } catch (error) {
      if (error && error.name === "AbortError") return
      this.fallbackDownload()
    }
  }

  async shareFile() {
    if (!this.hasImageUrlValue || !this.imageUrlValue) return null

    const response = await fetch(this.imageUrlValue)
    if (!response.ok) return null

    const blob = await response.blob()
    return new File([blob], this.filenameValue || "share.jpg", { type: "image/jpeg" })
  }

  fallbackDownload() {
    if (!this.hasImageUrlValue || !this.imageUrlValue) return

    const link = document.createElement("a")
    link.href = this.imageUrlValue
    link.download = this.filenameValue || "share.jpg"
    link.click()
  }
}
