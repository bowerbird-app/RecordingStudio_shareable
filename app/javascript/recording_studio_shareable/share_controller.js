import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = [
    "native", "preview", "previewStage", "previewFrame", "previewStatus", "previewRetry", "sheetSkeleton",
    "caption", "compose", "downloadButton", "downloadLoading", "copyButton", "copyLoading"
  ]
  static values = { url: String, title: String, text: String, imageUrl: String, filename: String }

  connect() {
    this.sheetRequest = 0
    this.sheetAbort = null
    this.pendingSheetUrl = null
    this.sheetFailed = false
    this.imageBusy = false
    this.opener = null
    this.previewObserver = null
    this.previewReadyTimeout = null
    this.previewReadyReceived = false
    this.previewWatchSrc = null
    this.previewLoad = this.previewFrameLoaded.bind(this)
    this.previewError = this.previewFailed.bind(this)
    this.prepareSheet = this.prepareSheet.bind(this)
    this.restoreFocus = this.restoreFocus.bind(this)
    this.previewReady = this.previewReady.bind(this)
    this.closeOnEscape = this.closeOnEscape.bind(this)
    window.addEventListener("message", this.previewReady)
    if (this.loader) {
      document.addEventListener("click", this.prepareSheet, true)
      document.addEventListener("keydown", this.closeOnEscape)
      this.bindModalClose()
    }
    this.revealNativeShare()
    this.bindPreview()
    this.syncCompose()
    this.revealCurrentShare()
  }

  disconnect() {
    this.abortSheetRequest()
    this.clearPreviewReadyTimeout()
    this.unbindPreview()
    window.removeEventListener("message", this.previewReady)
    if (!this.loader) return

    document.removeEventListener("click", this.prepareSheet, true)
    document.removeEventListener("keydown", this.closeOnEscape)
    this.unbindModalClose()
  }

  get loader() {
    return this.element.dataset.shareableLoader === "true"
  }

  async prepareSheet(event) {
    const trigger = event.target.closest("[data-shareable-sheet-url]")
    if (!trigger) return

    const url = trigger.getAttribute("data-shareable-sheet-url")
    if (!url) return

    event.preventDefault()
    this.opener = trigger
    const wasOpen = this.modalIsOpen()
    if (wasOpen) {
      this.showPendingPreview(trigger)
    } else {
      this.showPendingSheet()
      this.openModal(document.getElementById("shareable-sheet"))
    }

    await this.loadSheet(url, { open: !wasOpen })
  }

  async loadSheet(url, { open }) {
    this.abortSheetRequest()
    this.sheetAbort = new AbortController()
    const request = ++this.sheetRequest
    this.pendingSheetUrl = url
    this.sheetFailed = false

    try {
      const response = await fetch(url, {
        headers: { Accept: "text/html" },
        credentials: "same-origin",
        signal: this.sheetAbort.signal
      })
      if (request !== this.sheetRequest) return
      if (!response.ok) {
        this.recoverSheetFailure(open)
        return
      }

      const html = await response.text()
      if (request !== this.sheetRequest) return

      const next = new DOMParser().parseFromString(html, "text/html").getElementById("shareable-sheet")
      if (!next) {
        this.recoverSheetFailure(open)
        return
      }

      this.installSheet(next, { open })
    } catch (error) {
      if (error && error.name === "AbortError") return
      if (request !== this.sheetRequest) return
      this.recoverSheetFailure(open)
    }
  }

  abortSheetRequest() {
    if (!this.sheetAbort) return

    this.sheetAbort.abort()
    this.sheetAbort = null
  }

  showPendingSheet() {
    const skeleton = this.previewNode("sheetSkeleton")
    const status = this.previewNode("previewStatus")
    const retry = this.previewNode("previewRetry")
    this.clearSheetRetry()
    if (skeleton) skeleton.hidden = false
    if (status) status.hidden = true
    if (retry) retry.hidden = true
  }

  showPendingPreview(trigger) {
    const preview = this.previewNode("preview")
    const stage = this.previewNode("previewStage")
    const frame = this.previewNode("previewFrame")
    const status = this.previewNode("previewStatus")
    const retry = this.previewNode("previewRetry")
    const skeleton = this.previewNode("sheetSkeleton")
    if (!preview && !stage && !frame && !skeleton) return

    this.abortPreviewLoad(frame)
    this.clearSheetRetry()
    if (skeleton) skeleton.hidden = false
    if (preview) preview.setAttribute("aria-busy", "true")
    if (status) status.hidden = true
    if (retry) retry.hidden = true
    if (stage) this.sizePreviewStage(stage, trigger)
  }

  abortPreviewLoad(frame = this.previewNode("previewFrame")) {
    this.clearPreviewReadyTimeout()
    this.previewReadyReceived = false
    if (!frame) return

    const source = frame.getAttribute("src")
    if (source) frame.dataset.previewSrc = source
    delete frame.dataset.previewReady
    this.previewWatchSrc = null
    frame.hidden = true
    frame.removeAttribute("src")
  }

  sizePreviewStage(stage, trigger) {
    const width = trigger.getAttribute("data-shareable-preview-width")
    const height = trigger.getAttribute("data-shareable-preview-height")
    if (!width || !height) return

    const aspect = trigger.getAttribute("data-shareable-aspect-ratio") || `${width} / ${height}`
    const maxHeight = "var(--shareable-preview-max-height)"
    stage.style.aspectRatio = aspect
    stage.style.width = `min(100%, calc(${maxHeight} * ${width} / ${height}))`
    stage.style.height = "auto"
    stage.style.maxWidth = "100%"
    stage.style.maxHeight = maxHeight
    this.scalePreview()
  }

  recoverSheetFailure(wasOpening) {
    if (wasOpening && !this.modalIsOpen()) return

    this.sheetFailed = true
    const modal = document.getElementById("shareable-sheet")
    if (modal && this.pendingSheetUrl) modal.dataset.shareableSheetRetry = this.pendingSheetUrl
    this.hideSheetSkeleton()
    this.previewFailed({ force: true })
  }

  hideSheetSkeleton() {
    const skeleton = this.previewNode("sheetSkeleton")
    if (skeleton) skeleton.hidden = true
  }

  armPreviewFrame() {
    const frame = this.previewNode("previewFrame")
    if (!frame) return

    const source = frame.getAttribute("src") || frame.dataset.previewSrc
    if (!source) return

    frame.dataset.previewSrc = source
    this.bindPreview()
    if (frame.getAttribute("src") !== source) frame.setAttribute("src", source)
    this.watchPreview(frame)
  }

  clearSheetRetry() {
    const modal = document.getElementById("shareable-sheet")
    if (modal) delete modal.dataset.shareableSheetRetry
  }

  sheetRetryUrl() {
    return document.getElementById("shareable-sheet")?.dataset.shareableSheetRetry
  }

  loaderController() {
    const loader = document.querySelector("[data-shareable-loader='true']")
    if (!loader) return this.loader ? this : null

    return this.application.getControllerForElementAndIdentifier(
      loader,
      "recording-studio-shareable--share"
    )
  }

  previewNode(name) {
    const modal = document.getElementById("shareable-sheet")
    return modal?.querySelector(`[data-recording-studio-shareable--share-target='${name}']`) || null
  }

  installSheet(next, { open }) {
    const current = document.getElementById("shareable-sheet")
    if (!current) return

    if (this.modalIsOpen()) {
      this.adoptSheetController(current, next)
      this.copyShareValues(current, next)
      const nextDialog = next.querySelector("[role='dialog']")
      const dialog = current.querySelector("[role='dialog']")
      if (nextDialog && dialog) {
        dialog.replaceWith(nextDialog)
        this.keepDialogOpen(nextDialog)
      }
      this.armPreviewFrame()
      this.refreshSheet(current)
      return
    }

    const reopen = this.modalIsOpen() || open
    current.replaceWith(next)
    this.bindModalClose()
    this.armPreviewFrame()
    if (!reopen) return

    this.afterConnect(() => this.openModal(document.getElementById("shareable-sheet")))
  }

  keepDialogOpen(dialog) {
    dialog.classList.remove("opacity-0", "scale-95")
    dialog.style.opacity = "1"
    dialog.style.scale = "1"
  }

  afterConnect(callback) {
    requestAnimationFrame(() => requestAnimationFrame(callback))
  }

  adoptSheetController(current, next) {
    const nextController = next.getAttribute("data-controller") || ""
    if (!nextController.split(/\s+/).includes("recording-studio-shareable--share")) return

    const currentController = current.getAttribute("data-controller") || ""
    if (currentController.split(/\s+/).includes("recording-studio-shareable--share")) return

    current.setAttribute(
      "data-controller",
      [currentController, "recording-studio-shareable--share"].filter(Boolean).join(" ")
    )
  }

  copyShareValues(current, next) {
    const prefix = "data-recording-studio-shareable--share-"
    Array.from(current.attributes).forEach((attribute) => {
      if (attribute.name.startsWith(prefix)) current.removeAttribute(attribute.name)
    })
    Array.from(next.attributes).forEach((attribute) => {
      if (attribute.name.startsWith(prefix)) current.setAttribute(attribute.name, attribute.value)
    })
  }

  refreshSheet(modal) {
    this.afterConnect(() => {
      const share = this.application.getControllerForElementAndIdentifier(
        modal,
        "recording-studio-shareable--share"
      )
      share?.revealNativeShare()
      share?.bindPreview()
      share?.syncCompose()
      share?.revealCurrentShare()
    })
  }

  modalIsOpen() {
    const modal = document.getElementById("shareable-sheet")
    return Boolean(modal && modal.classList.contains("flex") && modal.getAttribute("aria-hidden") === "false")
  }

  openModal(modal, attempt = 0) {
    if (!modal) return

    const controller = this.application.getControllerForElementAndIdentifier(modal, "flat-pack--modal")
    if (controller) {
      controller.open()
      return
    }
    if (attempt >= 8) return

    requestAnimationFrame(() => this.openModal(modal, attempt + 1))
  }

  bindModalClose() {
    this.unbindModalClose()
    this.modalElement = document.getElementById("shareable-sheet")
    this.modalElement?.addEventListener("flat-pack:modal-closed", this.restoreFocus)
  }

  unbindModalClose() {
    this.modalElement?.removeEventListener("flat-pack:modal-closed", this.restoreFocus)
  }

  closeOnEscape(event) {
    if (event.key !== "Escape" || !this.modalIsOpen()) return

    const modal = document.getElementById("shareable-sheet")
    const controller = this.application.getControllerForElementAndIdentifier(modal, "flat-pack--modal")
    controller?.close()
  }

  restoreFocus() {
    this.abortSheetRequest()
    this.abortPreviewLoad()
    this.clearPreviewReadyTimeout()
    if (this.opener && typeof this.opener.focus === "function") this.opener.focus()
  }

  revealCurrentShare() {
    const current = this.element.querySelector("[data-controller~='flat-pack--overflow-row'] [aria-current='page']")
    current?.scrollIntoView({ inline: "nearest", block: "nearest" })
  }

  syncCompose() {
    if (!this.hasComposeTarget) return

    const caption = this.hasCaptionTarget ? this.captionTarget.value.trim() : this.textValue.trim()
    const href = this.composeHref(this.composeTarget.dataset.composeNetwork, this.composeTarget.dataset.composeUrl, caption)
    if (href) this.composeTarget.setAttribute("href", href)
  }

  composeHref(network, url, caption) {
    if (network === "x") return this.xHref(url, caption)
    if (network === "pinterest") return this.pinterestHref(url, caption)
    if (network === "email") return this.emailHref(url, caption)
    return null
  }

  xHref(url, caption) {
    const params = new URLSearchParams()
    if (caption) params.set("text", caption)
    if (url) params.set("url", url)
    const query = params.toString()
    return query ? `https://x.com/intent/tweet?${query}` : null
  }

  pinterestHref(url, caption) {
    if (!url) return null

    const params = new URLSearchParams({ url })
    if (caption) params.set("description", caption)
    return `https://pinterest.com/pin/create/button/?${params}`
  }

  emailHref(url, caption) {
    const subject = caption || url
    if (!subject) return null

    const body = [caption, url].filter(Boolean).filter((part, index, parts) => parts.indexOf(part) === index).join("\n")
    const params = new URLSearchParams({ subject, body })
    return `mailto:?${params}`
  }

  revealNativeShare() {
    if (typeof navigator.share !== "function" || !this.hasNativeTarget) return

    this.nativeTarget.hidden = false
    this.nativeTarget.classList.remove("hidden")
  }

  bindPreview() {
    this.unbindPreview()
    const stage = this.hasPreviewStageTarget ? this.previewStageTarget : this.previewNode("previewStage")
    const frame = this.hasPreviewFrameTarget ? this.previewFrameTarget : this.previewNode("previewFrame")
    if (!stage || !frame) return

    this.previewObserver = new ResizeObserver(() => this.scalePreview())
    this.previewObserver.observe(stage)
    this.scalePreview()
    if (!frame.getAttribute("src") && frame.dataset.previewSrc && !frame.dataset.previewReady) return

    this.watchPreview(frame)
  }

  unbindPreview() {
    if (!this.previewObserver) return

    this.previewObserver.disconnect()
    this.previewObserver = null
  }

  scalePreview() {
    const stage = this.hasPreviewStageTarget ? this.previewStageTarget : this.previewNode("previewStage")
    const frame = this.hasPreviewFrameTarget ? this.previewFrameTarget : this.previewNode("previewFrame")
    if (!stage || !frame) return

    const width = Number(frame.getAttribute("width"))
    if (!width || stage.clientWidth <= 0) return

    frame.style.transform = `scale(${stage.clientWidth / width})`
  }

  watchPreview(frame) {
    this.clearPreviewReadyTimeout()
    if (!frame || !frame.getAttribute("src")) return

    if (frame.dataset.previewReady === "true") {
      this.previewReadyReceived = true
      this.previewLoaded()
      return
    }

    const source = frame.getAttribute("src")
    this.listenForPreviewFrame(frame)
    if (this.previewWatchSrc === source && this.previewReadyTimeout) return

    this.previewReadyReceived = false
    this.previewWatchSrc = source
    frame.hidden = true
    this.previewReadyTimeout = setTimeout(() => {
      if (!this.previewReadyReceived) this.previewFailed({ force: true })
    }, 20000)
  }

  listenForPreviewFrame(frame) {
    if (frame.dataset.previewListen === "true") return

    frame.dataset.previewListen = "true"
    frame.addEventListener("load", this.previewLoad)
    frame.addEventListener("error", this.previewError)
  }

  previewReady(event) {
    const frame = this.hasPreviewFrameTarget ? this.previewFrameTarget : this.previewNode("previewFrame")
    if (!frame || event.source !== frame.contentWindow) return
    if (event.data !== "recording-studio-shareable:preview-ready") return
    if (!frame.getAttribute("src")) return

    this.previewReadyReceived = true
    frame.dataset.previewReady = "true"
    this.clearPreviewReadyTimeout()
    this.previewLoaded()
  }

  previewFrameLoaded() {
    const frame = this.hasPreviewFrameTarget ? this.previewFrameTarget : this.previewNode("previewFrame")
    if (!frame || !frame.getAttribute("src")) return
    if (this.previewReadyReceived || frame.dataset.previewReady === "true") {
      this.previewLoaded()
      return
    }

    this.clearPreviewReadyTimeout()
    this.previewReadyTimeout = setTimeout(() => {
      if (!this.previewReadyReceived) this.previewFailed({ force: true })
    }, 250)
  }

  clearPreviewReadyTimeout() {
    if (!this.previewReadyTimeout) return

    clearTimeout(this.previewReadyTimeout)
    this.previewReadyTimeout = null
  }

  previewLoaded() {
    const preview = this.hasPreviewTarget ? this.previewTarget : this.previewNode("preview")
    const status = this.hasPreviewStatusTarget ? this.previewStatusTarget : this.previewNode("previewStatus")
    const retry = this.hasPreviewRetryTarget ? this.previewRetryTarget : this.previewNode("previewRetry")
    const frame = this.hasPreviewFrameTarget ? this.previewFrameTarget : this.previewNode("previewFrame")
    if (preview) preview.setAttribute("aria-busy", "false")
    if (status) status.hidden = true
    if (retry) retry.hidden = true
    if (frame) frame.hidden = false
    this.scalePreview()
  }

  previewFailed(options = {}) {
    const frame = this.hasPreviewFrameTarget ? this.previewFrameTarget : this.previewNode("previewFrame")
    if (!options.force && frame && !frame.getAttribute("src")) return

    this.clearPreviewReadyTimeout()
    const preview = this.hasPreviewTarget ? this.previewTarget : this.previewNode("preview")
    const status = this.hasPreviewStatusTarget ? this.previewStatusTarget : this.previewNode("previewStatus")
    const retry = this.hasPreviewRetryTarget ? this.previewRetryTarget : this.previewNode("previewRetry")
    if (preview) preview.setAttribute("aria-busy", "false")
    if (status) {
      status.hidden = false
      status.textContent = "This image could not be loaded."
    }
    if (frame) frame.hidden = true
    if (retry) retry.hidden = false
  }

  retryPreview() {
    const retryUrl = this.sheetRetryUrl()
    if (retryUrl) {
      this.clearSheetRetry()
      this.showPendingSheet()
      this.showPendingPreview({ getAttribute: () => null })
      const loader = this.loaderController()
      loader?.loadSheet(retryUrl, { open: false })
      return
    }

    const frame = this.hasPreviewFrameTarget ? this.previewFrameTarget : this.previewNode("previewFrame")
    if (!frame) return

    const source = frame.dataset.previewSrc || frame.getAttribute("src")
    const status = this.hasPreviewStatusTarget ? this.previewStatusTarget : this.previewNode("previewStatus")
    const retry = this.hasPreviewRetryTarget ? this.previewRetryTarget : this.previewNode("previewRetry")
    const preview = this.hasPreviewTarget ? this.previewTarget : this.previewNode("preview")
    if (preview) preview.setAttribute("aria-busy", "true")
    if (status) status.hidden = true
    if (retry) retry.hidden = true
    frame.hidden = true
    frame.removeAttribute("src")
    if (source) {
      frame.dataset.previewSrc = source
      frame.setAttribute("src", source)
    }
    this.bindPreview()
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

  async downloadImage(event) {
    event.preventDefault()
    if (this.imageBusy) return

    const url = event.currentTarget.getAttribute("href")
    if (!url) {
      this.announceImageAction("This image could not be downloaded.", "warning")
      return
    }

    this.setImageBusy("download", true)
    try {
      const response = await fetch(url, { credentials: "same-origin" })
      if (!response.ok) throw new Error("download")

      const blob = await response.blob()
      const filename = this.filenameFromDisposition(response.headers.get("Content-Disposition")) ||
        this.filenameValue || "share.jpg"
      const objectUrl = URL.createObjectURL(blob)
      const link = document.createElement("a")
      link.href = objectUrl
      link.download = filename
      link.click()
      URL.revokeObjectURL(objectUrl)
    } catch (_error) {
      this.announceImageAction("This image could not be downloaded.", "warning")
    } finally {
      this.setImageBusy("download", false)
    }
  }

  filenameFromDisposition(header) {
    if (!header) return null

    const encoded = header.match(/filename\*=UTF-8''([^;]+)/i)
    if (encoded) return decodeURIComponent(encoded[1])

    const quoted = header.match(/filename="([^"]+)"/i)
    if (quoted) return quoted[1]

    const plain = header.match(/filename=([^;]+)/i)
    return plain ? plain[1].trim() : null
  }

  async copyImage(event) {
    event.preventDefault()
    if (this.imageBusy) return
    if (!this.hasImageUrlValue || !this.imageUrlValue) {
      this.announceImageAction("This image is not ready to copy.", "warning")
      return
    }

    this.setImageBusy("copy", true)
    try {
      if (!navigator.clipboard || typeof navigator.clipboard.write !== "function" || typeof ClipboardItem === "undefined") {
        this.announceImageAction("This browser cannot copy the image. Download it instead.", "warning")
        return
      }

      const png = await this.pngBlob()
      await navigator.clipboard.write([new ClipboardItem({ "image/png": png })])
      this.announceImageAction("Image copied.", "success")
    } catch (_error) {
      this.announceImageAction("This browser cannot copy the image. Download it instead.", "warning")
    } finally {
      this.setImageBusy("copy", false)
    }
  }

  setImageBusy(kind, busy) {
    this.imageBusy = busy
    const idle = kind === "download" ? this.actionNode("downloadButton") : this.actionNode("copyButton")
    const loading = kind === "download" ? this.actionNode("downloadLoading") : this.actionNode("copyLoading")
    if (idle) idle.hidden = busy
    if (loading) loading.hidden = !busy
  }

  actionNode(name) {
    if (name === "downloadButton" && this.hasDownloadButtonTarget) return this.downloadButtonTarget
    if (name === "downloadLoading" && this.hasDownloadLoadingTarget) return this.downloadLoadingTarget
    if (name === "copyButton" && this.hasCopyButtonTarget) return this.copyButtonTarget
    if (name === "copyLoading" && this.hasCopyLoadingTarget) return this.copyLoadingTarget
    return this.previewNode(name)
  }

  async pngBlob() {
    const response = await fetch(this.imageUrlValue, { credentials: "same-origin" })
    if (!response.ok) throw new Error("image")

    const blob = await response.blob()
    const bitmap = await createImageBitmap(blob)
    const canvas = document.createElement("canvas")
    canvas.width = bitmap.width
    canvas.height = bitmap.height
    canvas.getContext("2d").drawImage(bitmap, 0, 0)
    bitmap.close()

    const png = await new Promise((resolve) => canvas.toBlob(resolve, "image/png"))
    if (!png) throw new Error("png")

    return png
  }

  announceImageAction(text, style) {
    document.dispatchEvent(new CustomEvent("toast:add", { detail: { text: text, style: style } }))
  }
}
