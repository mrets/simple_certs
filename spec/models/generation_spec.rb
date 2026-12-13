require 'rails_helper'

describe Generation do
  context 'when testing start and end dates' do
    subject { build(:generation, start_date: start_date, end_date: end_date) }

    context 'when start date is before the end date' do
      let(:start_date) { 2.days.ago }
      let(:end_date) { 1.day.ago }

      it 'be valid' do
        expect(subject).to be_valid
      end
    end

    context 'when start date is equal to the end date' do
      let(:start_date) { 1.days.ago }
      let(:end_date) { 1.day.ago }

      it 'be valid' do
        expect(subject).to be_valid
      end
    end

    context 'when start date is after the end date' do
      let(:start_date) { 1.days.ago }
      let(:end_date) { 2.day.ago }

      it 'not be valid' do
        expect(subject).not_to be_valid
      end
    end

    context 'when the end date is in the future' do
      let(:start_date) { 1.days.ago }
      let(:end_date) { 1.day.from_now }

      it 'not be valid' do
        expect(subject).not_to be_valid
      end
    end

    context 'when the start date is in the future' do
      let(:start_date) { 1.days.from_now }
      let(:end_date) { 2.days.from_now }

      it 'not be valid' do
        expect(subject).not_to be_valid
      end
    end
  end

  # issue_certificate is called after_create
  describe '#issue_certificate' do
    subject { create(:generation, quantity: 5, certificate: nil) }
    let(:certificate) { subject.certificate }

    it 'creates a certificate with the same quantity as the generation' do
      expect(certificate.quantity).to eq(subject.quantity)
    end

    it 'creates a certificate with the same generator as the generation' do
      expect(certificate.generator).to eq(subject.generator)
    end

    it 'creates a certificate with the vintage as the same month as the end date' do
      expect(certificate.vintage_date).to eq(subject.end_date.beginning_of_month)
    end

    it 'creates a one certificate quantity associated with the created certificate' do
      expect(certificate.certificate_quantities.count).to eq(1)
    end
  end

  describe 'contiguous generation dates per generator' do
    let(:generator) { create(:generator) }
    subject { build(:generation, generator: generator, start_date: start_date, end_date: end_date) }

    context 'when the generator has no previous generations' do
      let(:start_date) { Date.new(2025, 3, 10) }
      let(:end_date) { Date.new(2025, 3, 20) }

      it 'is valid with any valid date range' do
        expect(subject).to be_valid
      end
    end

    context 'when the generator has a previous generation' do
      let!(:previous_generation) do
        create(:generation, generator: generator, start_date: Date.new(2025, 1, 1), end_date: Date.new(2025, 1, 31))
      end

      context 'when it starts the day after the previous generation ends' do
        let(:start_date) { Date.new(2025, 2, 1) }
        let(:end_date) { Date.new(2025, 2, 28) }

        it 'is valid' do
          expect(subject).to be_valid
        end
      end

      context 'when it leaves a gap after the previous generation' do
        let(:start_date) { Date.new(2025, 2, 2) }
        let(:end_date) { Date.new(2025, 2, 28) }

        it 'is not valid' do
          expect(subject).not_to be_valid
        end

        it 'names the expected start date in the error' do
          subject.valid?
          expect(subject.errors.full_messages.join(' ')).to include('2025-02-01')
        end
      end

      context 'when it overlaps the previous generation' do
        let(:start_date) { Date.new(2025, 1, 15) }
        let(:end_date) { Date.new(2025, 2, 15) }

        it 'is not valid' do
          expect(subject).not_to be_valid
        end
      end

      context 'when it duplicates the previous generation dates' do
        let(:start_date) { Date.new(2025, 1, 1) }
        let(:end_date) { Date.new(2025, 1, 31) }

        it 'is not valid' do
          expect(subject).not_to be_valid
        end
      end

      context 'when it is entirely before the previous generation (backfill)' do
        let(:start_date) { Date.new(2024, 12, 1) }
        let(:end_date) { Date.new(2024, 12, 31) }

        it 'is not valid' do
          expect(subject).not_to be_valid
        end
      end

      context 'when the same dates are used for a different generator' do
        subject { build(:generation, generator: create(:generator), start_date: Date.new(2025, 1, 1), end_date: Date.new(2025, 1, 31)) }

        it 'is valid' do
          expect(subject).to be_valid
        end
      end

      context 'when updating an existing generation' do
        it 'does not validate it against itself' do
          previous_generation.quantity = 50
          expect(previous_generation).to be_valid
        end
      end
    end

    context 'when the generator has multiple previous generations' do
      before do
        create(:generation, generator: generator, start_date: Date.new(2025, 1, 1), end_date: Date.new(2025, 1, 31))
        create(:generation, generator: generator, start_date: Date.new(2025, 2, 1), end_date: Date.new(2025, 2, 28))
      end

      context 'when it starts the day after the latest generation ends' do
        let(:start_date) { Date.new(2025, 3, 1) }
        let(:end_date) { Date.new(2025, 3, 31) }

        it 'is valid' do
          expect(subject).to be_valid
        end
      end

      context 'when it starts the day after an earlier generation ends' do
        let(:start_date) { Date.new(2025, 2, 1) }
        let(:end_date) { Date.new(2025, 2, 28) }

        it 'is not valid' do
          expect(subject).not_to be_valid
        end
      end
    end

    context 'when the previous generation is a single day' do
      before do
        create(:generation, generator: generator, start_date: Date.new(2025, 1, 15), end_date: Date.new(2025, 1, 15))
      end

      context 'when it starts on that same day' do
        let(:start_date) { Date.new(2025, 1, 15) }
        let(:end_date) { Date.new(2025, 1, 31) }

        it 'is not valid (end dates are inclusive)' do
          expect(subject).not_to be_valid
        end
      end

      context 'when it starts the next day' do
        let(:start_date) { Date.new(2025, 1, 16) }
        let(:end_date) { Date.new(2025, 1, 31) }

        it 'is valid' do
          expect(subject).to be_valid
        end
      end
    end

    context 'when required attributes are missing' do
      context 'when start_date is missing' do
        let(:start_date) { nil }
        let(:end_date) { Date.new(2025, 1, 31) }

        it 'is not valid and does not raise' do
          expect { subject.valid? }.not_to raise_error
          expect(subject).not_to be_valid
        end
      end

      context 'when end_date is missing' do
        let(:start_date) { Date.new(2025, 1, 1) }
        let(:end_date) { nil }

        it 'is not valid and does not raise' do
          expect { subject.valid? }.not_to raise_error
          expect(subject).not_to be_valid
        end
      end

      context 'when generator is missing' do
        subject { build(:generation, generator: nil) }

        it 'is not valid and does not raise' do
          expect { subject.valid? }.not_to raise_error
          expect(subject).not_to be_valid
        end
      end
    end
  end

  describe 'quantity' do
    subject { build(:generation, quantity: quantity) }

    [ 1, 100 ].each do |valid_quantity|
      context "when quantity is #{valid_quantity}" do
        let(:quantity) { valid_quantity }

        it 'is valid' do
          expect(subject).to be_valid
        end
      end
    end

    [ 0, -5, 1.5 ].each do |invalid_quantity|
      context "when quantity is #{invalid_quantity}" do
        let(:quantity) { invalid_quantity }

        it 'is not valid' do
          expect(subject).not_to be_valid
          expect(subject.errors[:quantity]).to be_present
        end
      end
    end
  end
end
