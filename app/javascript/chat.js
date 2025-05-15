// app/javascript/chat.js
document.addEventListener("DOMContentLoaded", () => {
  const chatBox = document.getElementById("chat-box")
  const form = document.getElementById("chat-form")
  const input = document.querySelector("input[name='content']")

  // 初始化EventSource
  const eventSource = new EventSource("/stream")

  eventSource.onmessage = (event) => {
    const message = JSON.parse(event.data)
    appendMessage(message)
    chatBox.scrollTop = chatBox.scrollHeight
  }

  form.addEventListener("submit", async (e) => {
    e.preventDefault()
    const content = input.value.trim()
    if (!content) return

    // 清空输入
    input.value = "";
    appendMessage({role: "user", content: content});

    // 发送请求
    await fetch("/chat", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "X-CSRF-Token": document.querySelector("[name='csrf-token']").content
      },
      body: JSON.stringify({ content })
    })
  })

  function appendMessage(message) {
    const div = document.createElement("div")
    div.className = `message ${message.role}`
    div.innerHTML = `<strong>${message.role.charAt(0).toUpperCase() + message.role.slice(1)}:</strong> ${message.content}`
    chatBox.appendChild(div)
  }
})