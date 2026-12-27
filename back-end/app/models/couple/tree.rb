class Couple
  class Tree
    def initialize(root)
      @root = root
      @visited = Set.new
      @pending = []
      links = GrandparentLink.unresolved.includes(:grandparent, :grandchild).order(:id)
      @by_grandparent = links.group_by(&:grandparent_id)
      @by_grandchild = links.group_by(&:grandchild_id)
    end

    def to_h(include_partners: true)
      tree = include_partners ? root_tree : build_tree(@root)
      @pending.each do |node, link|
        node[:children] ||= []
        node[:children] << pending_branch(link)
      end
      tree
    end

    private

    def root_tree
      couples = [@root.man, @root.woman].compact.flat_map(&:couples).uniq
      return build_tree(@root) unless couples.many?

      { id: "#{@root.uuid}-partners", attributes: { partners: true },
        children: couples.filter_map { |couple| build_tree(couple) } }
    end

    def build_tree(couple, parent = nil)
      return unless @visited.add?(couple.id)

      node = { id: couple.uuid, attributes: couple.decorate.tree_attributes(parent) }
      attach_links(node, couple)
      children = couple.child_couples.filter_map { |child| build_tree(child, couple) }
      node[:children] = children if children.any?
      node
    end

    def attach_links(node, couple)
      %i[man woman].each do |role|
        person = couple.public_send(role)
        next unless node[:attributes][role]

        links = @by_grandchild[person.id]
        node[:attributes][role][:pending_grandparents] = links.map(&:summary) if links
        @by_grandparent.delete(person.id)&.each { |link| @pending << [node, link] }
      end
    end

    def pending_branch(link)
      details = link.summary.merge(partner_id: only_partner(link.grandparent)&.uuid)
      { id: "grandchild-#{link.id}", attributes: { unknown_parent: details },
        children: link.grandchild.couples.map { |couple| grandchild_card(couple, link.grandchild) } }
    end

    def only_partner(person)
      partners = person.partners.reject(&:deleted?)
      partners.first if partners.one?
    end

    def grandchild_card(couple, grandchild)
      node = build_tree(couple) || { id: couple.uuid, attributes: couple.decorate.tree_attributes(nil) }
      role = couple.man_id == grandchild.id ? :man : :woman
      node[:attributes][role][:native] = true if node[:attributes][role]
      node
    end
  end
end
