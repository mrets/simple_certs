require 'rails_helper'

describe Certificate do
  let(:generator) { create(:generator) }
  let(:generation) { create(:generation, quantity: 5, generator: generator) }
  subject { generation.certificate }

  it 'sets the serial number base correctly' do
    expect(subject.sn_base).to match(/^#{subject.vintage_date.strftime('%Y-%m')}/)
  end

  it 'creates a certificate quantity with the same quantity' do
    expect(subject.certificate_quantities.map(&:quantity)).to eq([ 5 ])
  end

  it 'puts the certificate in the organizations default account' do
    expect(subject.certificate_quantities.map(&:account_id)).to eq([ generator.organization.default_account_id ])
  end

  describe 'unique certificate per generation' do
    let(:duplicate) { Certificate.new(generation: generation, generator: generator, quantity: 5) }

    it 'issues exactly one certificate when a generation is created' do
      expect(Certificate.where(generation: generation).count).to eq(1)
    end

    context 'when a second certificate is built for the same generation' do
      it 'is not valid' do
        expect(duplicate).not_to be_valid
      end

      it 'reports the error on generation_id' do
        duplicate.valid?
        expect(duplicate.errors[:generation_id]).to be_present
      end

      it 'is rejected by the database when validations are skipped' do
        expect { duplicate.save(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
      end
    end

    context 'when issue_certificate is called again on an existing generation' do
      it 'does not create another certificate' do
        generation
        expect { generation.issue_certificate }.not_to change(Certificate, :count)
      end

      it 'keeps the original certificate attached to the generation' do
        original = generation.certificate
        generation.issue_certificate
        expect(original.reload.generation_id).to eq(generation.id)
      end
    end
  end

  describe 'quantity' do
    [ 1, 100 ].each do |valid_quantity|
      context "when quantity is #{valid_quantity}" do
        it 'has no quantity errors' do
          certificate = Certificate.new(quantity: valid_quantity)
          certificate.valid?
          expect(certificate.errors[:quantity]).to be_empty
        end
      end
    end

    [ 0, -5, 1.5 ].each do |invalid_quantity|
      context "when quantity is #{invalid_quantity}" do
        it 'is not valid' do
          certificate = Certificate.new(quantity: invalid_quantity)
          certificate.valid?
          expect(certificate.errors[:quantity]).to be_present
        end
      end
    end
  end
end
