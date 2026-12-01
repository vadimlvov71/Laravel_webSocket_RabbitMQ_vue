<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

/**
 * POST /comments/preview: тот же CommentSanitizer, что при сохранении, но без записи в БД.
 */
class CommentPreviewTest extends TestCase
{
    use RefreshDatabase;

    public function test_returns_sanitized_html_without_saving(): void
    {
        $this->postJson('/comments/preview', [
            'text' => '<strong>Hi</strong> <a href="https://example.com" title="t">link</a> <script>alert(1)</script>',
        ])
            ->assertOk()
            ->assertExactJson([
                'text' => '<strong>Hi</strong> <a href="https://example.com" title="t" rel="nofollow ugc">link</a> '
                    .'&lt;script&gt;alert(1)&lt;/script&gt;',
            ]);

        $this->assertDatabaseCount('comments', 0);
    }

    /** Капча и вложение нужны только для отправки: предпросмотр без них. */
    public function test_does_not_require_captcha_or_author_fields(): void
    {
        $this->postJson('/comments/preview', ['text' => 'plain'])->assertOk()->assertJsonPath('text', 'plain');
    }

    /** Предпросмотр отклоняет ровно то же, что отклонит отправка, с той же ошибкой у поля text. */
    #[DataProvider('invalidTexts')]
    public function test_rejects_what_store_rejects(string $text): void
    {
        $preview = $this->postJson('/comments/preview', ['text' => $text])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('text')
            ->json('errors.text');

        $store = $this->postJson('/comments', ['text' => $text])->json('errors.text');

        $this->assertSame($store, $preview);
    }

    public static function invalidTexts(): array
    {
        return [
            'empty' => [''],
            'unclosed tag' => ['<strong>bold'],
            'javascript link' => ['<a href="javascript:alert(1)">x</a>'],
            'event handler' => ['<a href="https://x.com" onclick="alert(1)">x</a>'],
            'only tags' => ['<i></i>'],
            'too long' => [str_repeat('a', 5001)],
        ];
    }
}
