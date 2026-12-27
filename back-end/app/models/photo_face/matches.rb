# frozen_string_literal: true

class PhotoFace
  class Matches
    DISTANCE_LIMIT = 0.6
    LIKELY_DISTANCE = Suggestions::DISTANCE_LIMIT
    Match = Data.define(:face, :distance, :likely)

    def initialize(identity)
      @identity = identity
    end

    def examples
      @examples ||= example_faces.map { |face| PhotoFace.unpack(face.descriptor) }
    end

    def total = ranked.size

    def first(count)
      closest = ranked.first(count)
      faces = PhotoFace.where(id: closest.map(&:first)).includes(photo: [:album, { photo_attachment: :blob }])
                       .index_by(&:id)
      closest.map { |id, distance| match(faces.fetch(id), distance) }
    end

    private

    def match(face, distance)
      Match.new(face:, distance:, likely: distance <= LIKELY_DISTANCE && face.clear? && example_faces.first.clear?)
    end

    def example_faces
      @example_faces ||= begin
        signed = PhotoFace.comparable.joins(:tag).merge(PhotoTag.of(@identity)).to_a
        signed.select(&:clear?).presence || signed
      end
    end

    def ranked
      @ranked ||= examples.empty? ? [] : closest_on_each_photo.sort_by(&:last)
    end

    def closest_on_each_photo
      distances.group_by(&:first).values.map { |faces| faces.min_by(&:last).drop(1) }
    end

    def distances
      candidates.pluck(:photo_id, :id, :descriptor).filter_map do |photo_id, id, descriptor|
        distance, = Distance.nearest(PhotoFace.unpack(descriptor), examples, DISTANCE_LIMIT)
        [photo_id, id, distance] if distance
      end
    end

    def candidates
      PhotoFace.comparable.unsigned
               .where.not(photo_id: PhotoTag.of(@identity).select(:photo_id))
               .where.not(id: PhotoFaceRejection.of(@identity).select(:photo_face_id))
    end
  end
end
