const form = document.getElementById('composer');
const input = document.getElementById('question');
const send = document.getElementById('send');
const welcome = document.getElementById('welcome');
const messages = document.getElementById('messages');
const reset = document.getElementById('reset');

function refreshSendButton() {
    send.disabled = input.value.trim().length === 0;
}

function appendMessage(role, text) {
    const message = document.createElement('div');
    message.className = 'message ' + role;

    const author = document.createElement('strong');
    author.textContent = role === 'user' ? '나' : 'EnjoyTrip AI';

    const bubble = document.createElement('p');
    bubble.textContent = text;
    message.append(author, bubble);
    messages.append(message);
    messages.scrollTop = messages.scrollHeight;
}

for (const example of document.querySelectorAll('[data-question]')) {
    example.addEventListener('click', () => {
        input.value = example.dataset.question;
        refreshSendButton();
        input.focus();
    });
}

input.addEventListener('input', refreshSendButton);
input.addEventListener('keydown', (event) => {
    if (event.key === 'Enter' && !event.shiftKey && !event.isComposing && event.keyCode !== 229) {
        event.preventDefault();
        if (!event.repeat) form.requestSubmit();
    }
});

form.addEventListener('submit', (event) => {
    event.preventDefault();
    const question = input.value.trim();
    if (!question) return;

    welcome.hidden = true;
    messages.hidden = false;
    reset.hidden = false;
    appendMessage('user', question);
    input.value = '';
    refreshSendButton();
    input.focus();

    // 채팅 API를 연결할 때 받은 답변은 appendMessage('assistant', 답변)으로 표시합니다.
});

reset.addEventListener('click', () => {
    messages.replaceChildren();
    messages.hidden = true;
    reset.hidden = true;
    welcome.hidden = false;
    input.value = '';
    refreshSendButton();
    input.focus();
});
