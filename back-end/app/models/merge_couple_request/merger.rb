# frozen_string_literal: true

class MergeCoupleRequest
  class Merger
    Error = Class.new(StandardError)

    attr_reader :request

    def initialize(request)
      @request = request
    end

    def merge!
      MergeCoupleRequest.transaction do
        check!
        links = grandparent_pairs
        merge_couples! { repoint! }
        items.each { |item| merge_person!(item) }
        restore_grandparent_links!(links)
        request.update!(status: 'applied', applied_at: Time.current)
      end
    end

    private

    def check!
      request.lock!
      raise Error, 'This merge has already been applied.' unless request.draft?
      raise Error, 'A couple or person in this merge no longer exists.' unless complete?
    end

    def items
      @items ||= request.merge_ambiguous_items.includes(:person_a, :person_b).to_a
    end

    def complete?
      request.couple_a && request.couple_b && items.all? { |item| item.person_a && item.person_b }
    end

    def mapping
      @mapping ||= items.to_h { |item| [item.person_b_id, item.person_a_id] }
    end

    def mapped(id)
      mapping.fetch(id, id)
    end

    def merge_couples!
      values = couple_values
      request.update!(merged_couple: request.couple_b.attributes)
      request.couple_a.absorb!(request.couple_b)
      yield
      request.couple_a.update!(values)
    end

    def couple_values
      partners = Couple::PERSON_ROLES.to_h do |role|
        column = "#{role}_id"
        [column, mapped(request.couple_a.public_send(column) || request.couple_b.public_send(column))]
      end
      MergeCoupleRequest::MERGE_FIELDS.index_with { |field| request.chosen_value(field) }.merge(partners)
    end

    def repoint!
      repoint_possible_ancestors!
      mapping.each do |from, to|
        Person.where(father_id: from).update_all(father_id: to)
        Person.where(mother_id: from).update_all(mother_id: to)
        repoint_godparents!(from, to)
        repoint_photos!(from, to)
        repoint_albums!(from, to)
        repoint_photo_tags!(from, to)
        repoint_face_rejections!(from, to)
        [MediaItem, Document, DocumentGroup, Author].each do |model|
          model.where(person_id: from).update_all(person_id: to)
        end
        Couple.where(man_id: from).update_all(man_id: to)
        Couple.where(woman_id: from).update_all(woman_id: to)
      end
    end

    def repoint_godparents!(from, to)
      GodparentLink.where(person_id: from).find_each { |link| move_godparent_link!(link, person_id: to) }
      GodparentLink.where(godparent_id: from).find_each { |link| move_godparent_link!(link, godparent_id: to) }
    end

    def move_godparent_link!(link, changes)
      link.assign_attributes(changes)
      if link.person_id == link.godparent_id || duplicate_godparent_link?(link)
        link.destroy!
      else
        link.save!
      end
    end

    def duplicate_godparent_link?(link)
      scope = GodparentLink.where(person_id: link.person_id).where.not(id: link.id)
      if link.godparent_id
        scope.exists?(godparent_id: link.godparent_id)
      else
        scope.exists?(godparent_id: nil, name: link.name)
      end
    end

    def repoint_photos!(from, to)
      photos = Photo.where(person_id: from)
      existing_sources = Photo.where(person_id: to).where.not(facebook_photo_id: nil).select(:facebook_photo_id)
      photos.where(facebook_photo_id: existing_sources).update_all(facebook_photo_id: nil)
      photos.update_all(person_id: to)
    end

    def repoint_albums!(from, to)
      albums = Album.where(person_id: from)
      existing_sources = Album.where(person_id: to).where.not(facebook_url: nil).select(:facebook_url)
      albums.where(facebook_url: existing_sources).update_all(facebook_url: nil)
      albums.update_all(person_id: to)
    end

    def repoint_photo_tags!(from, to)
      already_marked = PhotoTag.where(person_id: to).select(:photo_id)
      PhotoTag.where(person_id: from).where.not(photo_id: already_marked).update_all(person_id: to)
    end

    def repoint_face_rejections!(from, to)
      already_rejected = PhotoFaceRejection.where(person_id: to).select(:photo_face_id)
      PhotoFaceRejection.where(person_id: from).where.not(photo_face_id: already_rejected).update_all(person_id: to)
    end

    def repoint_possible_ancestors!
      replaced = mapping.keys
      links = PossibleAncestor.where(ancestor_id: replaced).or(PossibleAncestor.where(descendant_id: replaced))
      links.find_each do |link|
        ancestor_id = mapped(link.ancestor_id)
        descendant_id = mapped(link.descendant_id)
        next if ancestor_id == descendant_id

        PossibleAncestor.find_or_create_by!(ancestor_id:, descendant_id:)
      end
    end

    def grandparent_pairs
      replaced = mapping.keys
      GrandparentLink.where(grandparent_id: replaced).or(GrandparentLink.where(grandchild_id: replaced))
                     .pluck(:grandparent_id, :grandchild_id)
    end

    def restore_grandparent_links!(pairs)
      pairs.each do |ancestor_id, descendant_id|
        grandparent_id = mapped(ancestor_id)
        grandchild = Person.find(mapped(descendant_id))
        next if grandparent_id == grandchild.id || grandchild.grandparent_ids.include?(grandparent_id)

        grandchild.grandparent_links.find_or_create_by!(grandparent_id:)
      end
    end

    def merge_person!(item)
      people = [item.person_a, item.person_b].each(&:reload)
      kept_blob, archived_blob = avatar_blobs(item)
      people.each { |person| person.avatar.detach }
      archive!(item, archived_blob)
      people.last.destroy!
      people.first.avatar.attach(kept_blob) if kept_blob
      people.first.update!(person_values(item))
    end

    def person_values(item)
      values = (MergeAmbiguousItem::MERGE_FIELDS - ['avatar']).index_with { |field| item.chosen_value(field) }
      values.merge(values.slice('father_id', 'mother_id').transform_values { |id| mapped(id) })
    end

    def avatar_blobs(item)
      blobs = item.merge_values('avatar')
      item.choice('avatar') == 'b' ? blobs.reverse : blobs
    end

    def archive!(item, blob)
      archive = item.create_merged_person!(
        merged_into: item.person_a, original_person_id: item.person_b.id, person_attributes: item.person_b.attributes
      )
      archive.avatar.attach(blob) if blob
    end
  end
end
