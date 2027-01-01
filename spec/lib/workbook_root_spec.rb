# frozen_string_literal: true

require 'spec_helper'

describe RubyXL::WorkbookRoot do
  def workbook_with_shared_drawing
    workbook = RubyXL::Workbook.new
    workbook.add_worksheet('Sheet2')

    workbook.worksheets.each { |sheet|
      image = RubyXL::BinaryImageFile.new(Pathname.new('/xl/media/image1.png'), 'PNG')
      drawing = RubyXL::DrawingFile.new(Pathname.new('/xl/drawings/drawing1.xml'), '<xdr:wsDr/>')
      drawing.generic_storage = [ image ]
      drawing.relationship_container =
        RubyXL::OOXMLRelationshipsFile.new(:relationships => [
          RubyXL::Relationship.new(:id => 'rId1', :type => image.class::REL_TYPE, :target => '../media/image1.png')
        ])
      sheet.generic_storage = [ drawing ]
      sheet.relationship_container =
        RubyXL::OOXMLRelationshipsFile.new(:relationships => [
          RubyXL::Relationship.new(:id => 'rId1', :type => drawing.class::REL_TYPE, :target => '../drawings/drawing1.xml')
        ])
    }

    workbook
  end

  describe '#stream' do
    it 'writes the content type of a workbook that is a template, has macros, or both' do
      { [ false, false ] => RubyXL::Workbook::CONTENT_TYPE,
        [ true,  false ] => RubyXL::Workbook::CONTENT_TYPE_TEMPLATE,
        [ false, true  ] => RubyXL::Workbook::CONTENT_TYPE_WITH_MACROS,
        [ true,  true  ] => RubyXL::Workbook::CONTENT_TYPE_TEMPLATE_WITH_MACROS }.each { |(template, macros), content_type|
        workbook = RubyXL::Workbook.new
        workbook.is_template = template
        workbook.macros = RubyXL::MacrosFile.new(Pathname.new('/xl/vbaProject.bin'), 'VBA') if macros

        content_types = Zip::File.open_buffer(workbook.stream).read('[Content_Types].xml')
        expect(content_types).to include(content_type)
      }
    end

    let(:binary_data) { workbook_with_shared_drawing.stream.read }

    it 'should keep the shared parts reachable from every sheet' do
      RubyXL::Parser.parse_buffer(binary_data).worksheets.each { |sheet|
        drawing = sheet.generic_storage.first
        expect(drawing).to be_an_instance_of(RubyXL::DrawingFile)
        image = drawing.generic_storage.first
        expect(image).to be_an_instance_of(RubyXL::BinaryImageFile)

        expect(image.xlsx_path.to_s).to eq('/xl/media/image1.png')
        expect(image.data).to eq('PNG')
      }
    end
  end
end
