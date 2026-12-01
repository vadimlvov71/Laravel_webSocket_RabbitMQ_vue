<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

/**
 * Предпросмотр комментария: проверяется только текст.
 * Имя, e-mail и ссылку форма показывает сама через {{ }}, а капча и вложение
 * нужны только при отправке: предпросмотр ничего не сохраняет.
 */
class PreviewCommentRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        return ['text' => StoreCommentRequest::textRules()];
    }
}
