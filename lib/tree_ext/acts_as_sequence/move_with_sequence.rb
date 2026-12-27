module TreeExt
  module ActsAsSequence
    module MoveWithSequence

      # Options:
      # :new_parent_id is required
      # :new_position is required
      # :jstree => true if the params come from the jstree v1.rc2, and need to be normalized
      def move_with_external_sequence(opts={})
        opts.assert_valid_keys :new_parent_id, :new_position, :jstree

        # setting virtual attributes
        self.new_parent_id  = opts[:new_parent_id]
        self.new_position   = opts[:new_position].to_i if opts[:new_position].present?

        normalize_jstree_position if opts[:jstree]

        if moving_to_new_parent?
          move_with_external_sequence_to_new_parent
        elsif moving_inside_siblings?
          move_with_external_sequence_inside_siblings
        end
      end

      # Il complesso, con i suoi discendenti e le loro unità, diventa un fondo a sé.
      # L'ordine resta quello che era: si rinumerano da 1 sia il nuovo fondo sia quello di partenza.
      def split_into_new_root
        return false if is_root?
        old_root = root
        done     = false

        transaction do
          remove_from_list
          raise ActiveRecord::Rollback unless update(:parent_id => nil)
          insert_at(self.class.roots.maximum(:position).to_i + 1) # in fondo ai fondi
          external_nodes_class.where(:fond_id => subtree_ids).update_all(:root_fond_id => id)

          # istanze nuove: i metodi sulla sequenza memorizzano gli id dell'albero
          [old_root.id, id].each do |root_id|
            node = self.class.find(root_id)
            node.update_active_sequence
            node.update_full_external_sequence
          end
          done = true
        end

        reload if done
        done
      end

      private

      def move_with_external_sequence_inside_siblings
        transaction do
          move_inside_siblings
          update_full_sequence_for_moved_node
          if has_external_nodes?
            update_full_external_sequence
          else
            true
          end
        end
      end

      def move_with_external_sequence_to_new_parent
        transaction do
          move_to_new_parent
          update_full_sequence_for_moved_node
          if has_external_nodes?
            update_full_external_sequence
          else
            true
          end
        end
      end

    end
  end
end

