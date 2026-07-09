@EndUserText.label: 'Node Tree abstract entity'
define abstract entity ZI_NODE_TREE
{
   NodeId      : abap.string(0);
    SemanticId  : abap.string(0);
    ParentId    : abap.string(0);
    NodePath    : abap.string(0);
    NodeType    : abap.string(0);
    NodeName    : abap.string(0);
    NodeAlias   : abap.string(0);
    OffsetStart : abap.int4;
    OffsetEnd   : abap.int4;
    Seq         : abap.int4;
    Depth       : abap.int4; 
}
