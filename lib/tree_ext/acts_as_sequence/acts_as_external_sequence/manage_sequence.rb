module TreeExt
  module ActsAsExternalSequence
    module ManageSequence

      # When a model acts_as_external_nodes, its sequence depends first of all on
      # the structure of the external tree it belongs to.
      # So the way to update the sequence in the current model, is finding the root
      # of its external tree, and then updating the external sequence
      # of the external root
      def rebuild_sequence_for_structural_root
        structural_root.rebuild_external_sequence if structural_root
      end

      def update_sequence_for_structural_root
        structural_root.update_full_external_sequence if structural_root
      end

      def insert_in_external_sequence
        # nel cestino le unità non hanno numero: lo ricevono al ripristino del complesso
        return if send(self.class.external_parent_association_name).trashed?
        if id.present? && total_external_nodes == 1
          initialize_root_external_sequence
        else
          update_sequence_in_new_external_node
        end
      end

      private

      def total_external_nodes
        self.class.where({self.class.external_parent_foreign_key.to_sym => structural_root.subtree_ids}).count("id")
      end

      def initialize_root_external_sequence
        self.class.where({:id => id}).update_all("sequence_number = 1") if id.present?
      end

      def update_sequence_in_new_external_node
        if id.present?
          self.class.
          where("sequence_number > #{last_sequence_number} AND fond_id IN (#{structural_root.subtree_ids.join(', ')})").
          update_all("sequence_number = sequence_number+1")

          self.class.where({:id => id}).update_all("sequence_number = #{last_sequence_number + 1}")
        end
      end

    end
  end
end

