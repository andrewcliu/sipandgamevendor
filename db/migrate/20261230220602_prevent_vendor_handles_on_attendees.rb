class PreventVendorHandlesOnAttendees < ActiveRecord::Migration[7.2]
  def up
    # 1. Move marketplace_requests from matching attendees to their vendor account
    #    and delete those attendee accounts (using the most recent vendor row if duplicated)
    execute <<~SQL
      WITH vendor_lookup AS (
        SELECT DISTINCT ON (lower(trim(both '@' from coalesce(ig_handle, ''))))
          id AS vendor_id,
          lower(trim(both '@' from coalesce(ig_handle, ''))) AS norm_handle
        FROM vendors
        WHERE trim(both '@' from coalesce(ig_handle, '')) <> ''
        ORDER BY lower(trim(both '@' from coalesce(ig_handle, ''))), id DESC
      ),
      matched_attendees AS (
        SELECT
          a.id AS attendee_id,
          v.vendor_id
        FROM attendees a
        INNER JOIN vendor_lookup v
          ON lower(trim(both '@' from coalesce(a.ig_handle, ''))) = v.norm_handle
        WHERE trim(both '@' from coalesce(a.ig_handle, '')) <> ''
      )
      UPDATE marketplace_requests mr
      SET vendor_id = ma.vendor_id,
          attendee_id = NULL
      FROM matched_attendees ma
      WHERE mr.attendee_id = ma.attendee_id;

      DELETE FROM attendees a
      USING vendors v
      WHERE trim(both '@' from coalesce(a.ig_handle, '')) <> ''
        AND lower(trim(both '@' from coalesce(a.ig_handle, ''))) =
            lower(trim(both '@' from coalesce(v.ig_handle, '')));
    SQL

    # 2. Enforce uniqueness on normalized attendee ig_handle
    add_index :attendees,
              "LOWER(TRIM(BOTH '@' FROM ig_handle))",
              unique: true,
              where: "ig_handle IS NOT NULL AND TRIM(ig_handle) <> ''",
              name: "index_attendees_on_normalized_ig_handle"

    # 3. Block future inserts/updates on attendees that match a vendor ig_handle
    execute <<~SQL
      CREATE OR REPLACE FUNCTION prevent_vendor_ig_handle_on_attendees()
      RETURNS trigger AS $$
      DECLARE
        normalized_handle text;
      BEGIN
        normalized_handle := lower(trim(both '@' from coalesce(NEW.ig_handle, '')));
        IF normalized_handle = '' THEN
          RETURN NEW;
        END IF;

        IF EXISTS (
          SELECT 1
          FROM vendors
          WHERE lower(trim(both '@' from coalesce(ig_handle, ''))) = normalized_handle
        ) THEN
          RAISE EXCEPTION 'Instagram handle % belongs to a vendor and cannot be used for an attendee', NEW.ig_handle
            USING ERRCODE = 'check_violation';
        END IF;

        RETURN NEW;
      END;
      $$ LANGUAGE plpgsql;

      CREATE TRIGGER trg_prevent_vendor_ig_handle_on_attendees
      BEFORE INSERT OR UPDATE OF ig_handle ON attendees
      FOR EACH ROW
      EXECUTE FUNCTION prevent_vendor_ig_handle_on_attendees();
    SQL
  end

  def down
    execute <<~SQL
      DROP TRIGGER IF EXISTS trg_prevent_vendor_ig_handle_on_attendees ON attendees;
      DROP FUNCTION IF EXISTS prevent_vendor_ig_handle_on_attendees();
    SQL

    remove_index :attendees, name: "index_attendees_on_normalized_ig_handle"
  end
end