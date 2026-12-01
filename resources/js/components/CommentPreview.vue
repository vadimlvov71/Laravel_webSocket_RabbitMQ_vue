<script setup>
// Карточка предпросмотра в форме: выглядит как комментарий в списке (CommentNode).
// html — ответ POST /comments/preview, уже очищенный CommentSanitizer на сервере,
// поэтому его, и только его, выводим через v-html. Остальные поля через {{ }}.
import { computed } from 'vue';

const props = defineProps({
    form: { type: Object, required: true },        // user_name, email, home_page, text
    html: { type: String, default: '' },
    loading: { type: Boolean, default: false },
    imageUrl: { type: String, default: '' },       // уменьшенная картинка, которая уйдёт на сервер
    textHead: { type: String, default: '' },       // первые строки TXT
    fileName: { type: String, default: '' },
});

// ссылку показываем только если её примет сервер (url:http,https)
const homePage = computed(() => {
    try {
        const u = new URL(props.form.home_page);
        return ['http:', 'https:'].includes(u.protocol) ? u.href : '';
    } catch {
        return '';
    }
});

const now = new Date().toLocaleString();
</script>

<template>
    <section aria-label="Comment preview" class="rounded-md border border-dashed border-blue-300 bg-blue-50/40 p-3">
        <div class="mb-2 flex items-center justify-between text-xs font-semibold uppercase tracking-wide text-blue-700">
            <span>Preview</span>
            <span v-if="loading" class="font-normal normal-case text-gray-500" aria-hidden="true">updating…</span>
        </div>

        <div class="rounded-md border border-gray-200 bg-white p-3" :class="{ 'opacity-60': loading }">
            <div class="flex flex-wrap items-center gap-x-3 gap-y-1 text-xs text-gray-500">
                <span class="font-semibold text-gray-800">{{ form.user_name || 'Your name' }}</span>
                <span v-if="form.email" class="break-all">{{ form.email }}</span>
                <a v-if="homePage" :href="homePage" target="_blank" rel="nofollow noopener"
                   class="break-all text-blue-600 hover:underline">{{ form.home_page }}</a>
                <time>{{ now }}</time>
            </div>

            <div v-if="html" class="comment-text mt-2 break-words text-sm text-gray-800" v-html="html"></div>
            <p v-else class="mt-2 text-sm italic text-gray-400">Nothing to preview yet. Start typing the text.</p>

            <img v-if="imageUrl" :src="imageUrl" :alt="`Attachment ${fileName}`"
                 class="mt-2 block h-auto max-h-32 w-auto max-w-full rounded border border-gray-200" />
            <pre v-else-if="textHead" class="mt-2 max-h-32 overflow-hidden whitespace-pre-wrap break-words rounded border border-gray-200 bg-gray-50 p-2 font-mono text-xs text-gray-700">{{ textHead }}</pre>
        </div>
    </section>
</template>
