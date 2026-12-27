# frozen_string_literal: true

class PhotoFace
  class Suggestions
    DISTANCE_LIMIT = 0.45
    Suggestion = Data.define(:face, :tag, :distance)

    def initialize(photo)
      @photo = photo
    end

    def all
      nearest = faces.filter_map { |face| suggestion_for(face) }
      nearest.group_by { |suggestion| suggestion.tag.identity }.values.map { |same| same.min_by(&:distance) }
    end

    private

    def suggestion_for(face)
      tags = examples.reject { |tag| rejected(face).include?(tag.identity) }
      distance, index = Distance.nearest(PhotoFace.unpack(face.descriptor), numbers.values_at(*tags.map(&:id)),
                                         DISTANCE_LIMIT)
      Suggestion.new(face:, tag: tags[index], distance:) if distance
    end

    def faces = @photo.faces.clear.unsigned.includes(:rejections)

    def rejected(face) = face.rejections.map(&:identity)

    def examples
      @examples ||= begin
        signed = @photo.tags.map(&:identity)
        PhotoTag.examples.merge(PhotoFace.clear).reject { |tag| signed.include?(tag.identity) }
      end
    end

    def numbers
      @numbers ||= examples.to_h { |tag| [tag.id, PhotoFace.unpack(tag.face.descriptor)] }
    end
  end
end
