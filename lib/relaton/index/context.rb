# frozen_string_literal: true

module Relaton
  module Index
    # This gem's per-Ractor state.
    #
    # A class variable cannot be read from a non-main Ractor at all, and a
    # class instance variable only when the value it holds is shareable; both
    # raise `Ractor::IsolationError` otherwise. The index pool, the
    # configuration and the file locks are none of them shareable — a Mutex
    # never is — so every Ractor keeps its own copy in its own storage, built
    # on first use.
    module Context
      # The slot this gem's state occupies in a Ractor's local storage.
      KEY = :relaton_index_context

      class << self
        # @return [Hash] this Ractor's slots
        def slots
          store = ::Ractor.current[KEY]
          return store if store

          ::Ractor.current[KEY] = {}
        end

        # @param name [Symbol] the slot to read
        # @return [Object] the slot's value, built by the block when empty
        def fetch(name)
          slots[name] ||= yield
        end

        # Drop a slot; the next access builds it again (the spec seam).
        #
        # @param name [Symbol]
        # @return [void]
        def reset(name)
          slots.delete(name)
        end
      end
    end
  end
end
