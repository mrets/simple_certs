require 'rails_helper'

describe CertificateQuantity do
  let(:generation) { create(:generation, quantity: 100) }
  let(:certificate) { generation.certificate }
  subject(:piece) { certificate.certificate_quantities.first }

  def quantities
    certificate.certificate_quantities.reload.map(&:quantity)
  end

  describe '#split' do
    context 'when splitting off a valid amount' do
      before { piece.split(30) }

      it 'keeps the split amount on the original piece' do
        expect(piece.reload.quantity).to eq(30)
      end

      it 'creates a new piece with the remainder' do
        expect(quantities).to match_array([ 30, 70 ])
      end

      it 'leaves both pieces active' do
        expect(certificate.certificate_quantities.reload.map(&:status)).to eq([ 'active', 'active' ])
      end

      it 'keeps both pieces in the same account' do
        expect(certificate.certificate_quantities.reload.map(&:account_id).uniq).to eq([ piece.account_id ])
      end
    end

    context 'when splitting repeatedly' do
      it 'preserves the certificate total' do
        piece.split(60)
        remainder = certificate.certificate_quantities.reload.find { |p| p.id != piece.id }
        remainder.split(15)
        piece.reload.split(20)

        expect(quantities).to match_array([ 20, 40, 15, 25 ])
        expect(quantities.sum).to eq(certificate.quantity)
      end
    end

    [ 0, 100, 150 ].each do |invalid_amount|
      context "when splitting off #{invalid_amount} of 100" do
        it 'raises and leaves the pieces unchanged' do
          expect { piece.split(invalid_amount) }.to raise_error(ActiveRecord::RecordInvalid)
          expect(quantities).to eq([ 100 ])
        end

        it 'explains the allowed split range' do
          expect { piece.split(invalid_amount) }.to raise_error(ActiveRecord::RecordInvalid, /between 1 and 99/)
        end
      end
    end

    context 'when the piece is retired' do
      before { piece.retire }

      it 'raises and leaves the pieces unchanged' do
        expect { piece.split(30) }.to raise_error(ActiveRecord::RecordInvalid)
        expect(quantities).to eq([ 100 ])
      end
    end

    context 'when the piece is in transit' do
      before { piece.update!(status: 'intransit', to_organization: create(:organization)) }

      it 'raises and leaves the pieces unchanged' do
        expect { piece.split(30) }.to raise_error(ActiveRecord::RecordInvalid)
        expect(quantities).to eq([ 100 ])
      end
    end
  end

  describe 'quantity' do
    [ 1, 100 ].each do |valid_quantity|
      context "when quantity is #{valid_quantity}" do
        it 'is valid' do
          piece.quantity = valid_quantity
          expect(piece).to be_valid
        end
      end
    end

    [ 0, -5, 1.5 ].each do |invalid_quantity|
      context "when quantity is #{invalid_quantity}" do
        it 'is not valid' do
          piece.quantity = invalid_quantity
          expect(piece).not_to be_valid
          expect(piece.errors[:quantity]).to be_present
        end
      end
    end
  end
end
