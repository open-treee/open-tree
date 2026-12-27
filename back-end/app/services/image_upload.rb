class ImageUpload
  InvalidImage = Class.new(StandardError)
  EXTENSIONS = { 'image/jpeg' => 'jpg', 'image/png' => 'png', 'image/webp' => 'webp' }.freeze
  CONTENT_TYPES = EXTENSIONS.keys.freeze
  INVALID_IMAGE = 'Choose a JPEG, PNG or WebP image.'

  def self.call(upload)
    raise InvalidImage, INVALID_IMAGE unless upload.is_a?(ActionDispatch::Http::UploadedFile)

    from_io(upload.tempfile, filename: upload.original_filename)
  end

  def self.from_io(io, filename: nil)
    content_type = Marcel::MimeType.for(io)
    extension = EXTENSIONS.fetch(content_type) { raise InvalidImage, INVALID_IMAGE }
    io.rewind
    ActiveStorage::Blob.create_and_upload!(io:, filename: filename || "photo.#{extension}", content_type:, identify: false)
  end
end
