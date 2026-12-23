# frozen_string_literal: true

# Idempotent coverage rows for the dummy visual share demo.
module CoverageShareDemo
  KIT_NAME = "Studio press kit"
  FIRST_TITLE = "Night session in the live room"
  SECOND_TITLE = "Editors asked for the quiet hours"
  Row = Struct.new(:key, :coverage, :press_kit, keyword_init: true)

  class << self
    def rows
      ensure!
      [
        row(:night, FIRST_TITLE),
        row(:quiet, SECOND_TITLE)
      ]
    end

    def featured
      ensure!
      PressCoverage.find_by!(title: FIRST_TITLE)
    end

    def press_kit
      ensure!
      PressKit.find_by!(name: KIT_NAME)
    end

    def ensure!
      previous_actor = Current.actor
      Current.actor ||= demo_actor
      kit = PressKit.find_or_create_by!(name: KIT_NAME) { |record| record.handle = "@bowerbirdstudio" }
      kit.update!(handle: "@bowerbirdstudio") if kit.handle.blank?
      ensure_recording!(kit)
      [FIRST_TITLE, SECOND_TITLE].each { |title| ensure_coverage!(title) }
    ensure
      Current.actor = previous_actor
    end

    private

    def row(key, title)
      Row.new(key: key, coverage: PressCoverage.find_by!(title: title), press_kit: PressKit.find_by!(name: KIT_NAME))
    end

    def ensure_coverage!(title)
      coverage = PressCoverage.find_or_create_by!(title: title) do |record|
        record.outlet = "Night Owl Press"
        record.quote = "The room stays quiet enough to hear the guitar breathe."
        record.printable = true
      end
      ensure_recording!(coverage)
      coverage
    end

    def ensure_recording!(recordable)
      existing = RecordingStudio::Recording.kept.where(recordable: recordable).order(:created_at, :id).last
      return existing if existing

      root = RecordingStudio.create_root_recording!(workspace, actor: Current.actor)
      folder_recording = child_recording(folder, root, root)
      child_recording(recordable, root, folder_recording)
    end

    def child_recording(recordable, root_recording, parent_recording)
      RecordingStudio::Recording.kept.find_by(
        root_recording: root_recording,
        parent_recording: parent_recording,
        recordable: recordable
      ) || RecordingStudio.record!(
        action: "created",
        recordable: recordable,
        root_recording: root_recording,
        parent_recording: parent_recording
      ).recording
    end

    def workspace
      Workspace.find_or_create_by!(name: "Studio Workspace")
    end

    def folder
      Folder.find_or_create_by!(name: "Product Docs")
    end

    def demo_actor
      User.find_or_create_by!(email: "admin@admin.com") do |user|
        user.password = "Password"
        user.password_confirmation = "Password"
      end
    end
  end
end
