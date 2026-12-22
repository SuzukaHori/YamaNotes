# frozen_string_literal: true

# ユーザーがアップロードした画像を扱うため、libvips が「信頼できない入力には向かない」と
# 印を付けている読み込み処理を使えないようにする。JPEG・PNG・WebP の処理には影響しない。
Vips.block_untrusted(true)
