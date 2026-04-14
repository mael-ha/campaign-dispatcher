import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["textarea"]

  loadSample() {
    const sampleData = [
      "Alice Johnson, alice.johnson@example.com",
      "Bob Williams, bob.williams@example.com",
      "Carol Davis, carol.davis@example.com",
      "David Brown, david.brown@example.com",
      "Emma Wilson, emma.wilson@example.com",
      "Frank Miller, frank.miller@example.com",
      "Grace Taylor, grace.taylor@example.com",
      "Henry Anderson, henry.anderson@example.com",
      "Ivy Thomas, ivy.thomas@example.com",
      "Jack Martinez, jack.martinez@example.com"
    ].join("\n")

    this.textareaTarget.value = sampleData
    this.textareaTarget.focus()
  }
}
