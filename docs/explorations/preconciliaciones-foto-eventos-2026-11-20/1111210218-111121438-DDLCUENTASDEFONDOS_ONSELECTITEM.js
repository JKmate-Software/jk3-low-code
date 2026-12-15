if(value){
    JKSelectInstances["ddlConciliaciones"].filtros = {COD_CUENTA_ENTRA: value};
}else{
    JKSelectInstances["ddlConciliaciones"].filtros = {};
    JKSelectInstances["ddlConciliaciones"].clean();
}