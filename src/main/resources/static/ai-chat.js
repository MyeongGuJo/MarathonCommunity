const form = document.getElementById('composer');
const input = document.getElementById('question');
const send = document.getElementById('send');
const welcome = document.getElementById('welcome');
const messages = document.getElementById('messages');
const reset = document.getElementById('reset');
const statusText = document.getElementById('chat-status');
const sourceLabel = statusText.textContent;
let pending = false;

function refreshSendButton() {
    send.disabled = pending || input.value.trim().length === 0;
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

form.addEventListener('submit', async (event) => {
    event.preventDefault();
    const question = input.value.trim();
    if (!question || pending) return;

    welcome.hidden = true;
    messages.hidden = false;
    reset.hidden = false;
    appendMessage('user', question);
    pending = true;
    reset.disabled = true;
    statusText.textContent = '답변을 준비하고 있어요…';
    input.value = '';
    refreshSendButton();
    input.focus();

    try {
        const response = await fetch('./ai/chat', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ message: question })
        });
        const data = await response.json().catch(() => ({}));
        if (!response.ok || !data.answer) {
            throw new Error(data.message || '답변을 받지 못했어요. 잠시 후 다시 시도해 주세요.');
        }
        appendMessage('assistant', data.answer);
        statusText.textContent = sourceLabel;
    } catch (error) {
        statusText.textContent = error instanceof TypeError
            ? '서버에 연결할 수 없어요. 연결을 확인한 뒤 다시 보내 주세요.'
            : error.message;
        if (!input.value) input.value = question;
    } finally {
        pending = false;
        reset.disabled = false;
        refreshSendButton();
    }
});

reset.addEventListener('click', () => {
    messages.replaceChildren();
    messages.hidden = true;
    reset.hidden = true;
    welcome.hidden = false;
    input.value = '';
    statusText.textContent = sourceLabel;
    refreshSendButton();
    input.focus();
});
