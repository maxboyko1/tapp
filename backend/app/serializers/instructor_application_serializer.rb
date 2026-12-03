# frozen_string_literal: true

# Custom application serializer for the instructor routes. In addition to the usual
# application fields, we pass a minimal, read-only summary of the applicant's
# assignments (with a pending or accepted offer) across all positions in the
# application's session, so instructors can see where else an applicant is placed.
#
# We create the assignment summaries so that only the position, hours and offer
# status are exposed: the full Assignment serializer includes some data
# that should not be visible to instructors of other courses.
class InstructorApplicationSerializer < ApplicationSerializer
    VISIBLE_OFFER_STATUSES = %w[pending accepted].freeze

    attributes :assignment_summaries

    def assignment_summaries
        object.applicant.assignments.filter_map do |assignment|
            next unless assignment.position.session_id == object.session_id

            status = assignment.active_offer_status
            next unless VISIBLE_OFFER_STATUSES.include?(status)

            {
                position_id: assignment.position_id,
                hours: hours_for(assignment),
                active_offer_status: status
            }
        end
    end

    private

    # Same result as `Assignment#hours`, but computed in Ruby so that it uses the
    # preloaded `wage_chunks` instead of issuing a SUM query per assignment.
    def hours_for(assignment)
        chunks = assignment.wage_chunks
        chunks.empty? ? assignment.position.hours_per_assignment : chunks.sum(&:hours)
    end
end
