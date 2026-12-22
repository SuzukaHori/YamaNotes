# frozen_string_literal: true

module Arrival::Image
  extend ActiveSupport::Concern

  MAX_WIDTH        = 400
  MAX_HEIGHT       = 400
  ACCEPTED_FORMATS = %w[image/png image/jpeg].freeze
  WEBP_CONTENT_TYPE = 'image/webp'

  included do
    has_one_attached :image

    validate :image_content_type_must_be_valid, if: -> { image.attached? }
    validate :image_size_must_be_within_limit,  if: -> { image.attached? }
  end

  def attach_image(uploaded_file)
    image.attach(resize_image(uploaded_file))
  end

  private

  def resize_image(uploaded_file)
    return uploaded_file unless convertible?(uploaded_file)

    output = ImageProcessing::Vips
             .source(uploaded_file.path)
             .convert('webp')
             .resize_to_limit(MAX_WIDTH, MAX_HEIGHT)
             .saver(keep: :icc) # 位置情報などのメタデータを削除し、色の情報（ICC プロファイル）だけを残す
             .call
    filename = "#{File.basename(uploaded_file.original_filename, '.*')}.webp"
    { io: output, filename:, content_type: WEBP_CONTENT_TYPE }
  end

  # ブラウザが申告した形式は実際と違うことがあるため、バリデーションと同じくファイルの中身から判定する。
  # WebP もバリデーションを通るので、メタデータが残らないように変換の対象にする。
  def convertible?(uploaded_file)
    content_type = Marcel::MimeType.for(
      Pathname(uploaded_file.path),
      name: uploaded_file.original_filename,
      declared_type: uploaded_file.content_type
    )
    [*ACCEPTED_FORMATS, WEBP_CONTENT_TYPE].include?(content_type)
  end

  def image_content_type_must_be_valid
    return if ACCEPTED_FORMATS.include?(image.content_type) || image.content_type == WEBP_CONTENT_TYPE

    errors.add(:image, :invalid_content_type)
  end

  def image_size_must_be_within_limit
    return if image.byte_size <= 5.megabytes

    errors.add(:image, :too_large)
  end
end
